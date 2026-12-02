import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/features/scanner/barcode/gs1_parser.dart';
import 'package:dispensa_livre/features/scanner/expiry_ocr/expiry_date_parser.dart';
import 'package:dispensa_livre/features/scanner/camera/camera_image_converter.dart';
import 'package:dispensa_livre/features/scanner/presentation/camera_flow_state.dart';

export 'package:dispensa_livre/features/scanner/presentation/camera_flow_state.dart';

enum ScannerMode { barcode, expiry }

class ScannerView extends StatefulWidget {
  final ScannerMode mode;
  final bool isActive;
  final FutureOr<void> Function(String barcode, DateTime? gs1ExpiryDate)? onBarcodeScanned;
  final FutureOr<void> Function(DateTime date, bool isHighConfidence)? onExpiryScanned;
  final VoidCallback onManualFallback;

  const ScannerView({
    super.key,
    this.mode = ScannerMode.barcode,
    this.isActive = true,
    this.onBarcodeScanned,
    this.onExpiryScanned,
    required this.onManualFallback,
  });

  @override
  State<ScannerView> createState() => ScannerViewState();
}

class ScannerViewState extends State<ScannerView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  CameraController? _controller;
  BarcodeScanner? _barcodeScanner;
  TextRecognizer? _textRecognizer;
  CameraDescription? _camera;

  // State Machine: single source of truth for flow state and progressive guidance
  CameraFlowState _flowState = CameraFlowState.idle;
  GuidanceLevel _guidance = GuidanceLevel.standard;

  bool _isTorchOn = false;
  bool _isProcessingFrame = false;
  int _seenCandidateCount = 0;

  // Timers managed deterministically across state transitions
  Timer? _loadingTimer;
  Timer? _initTimeoutTimer;
  Timer? _guidanceTimer;
  Timer? _timeoutTimer;
  Timer? _cooldownTimer;

  // 2-frame stability check (AC2.3)
  String? _lastCandidate;
  int _consecutiveFrames = 0;
  DateTime? _candidateGs1Expiry;

  // Expiry OCR candidates
  DateTime? _lastExpiryCandidate;
  int _consecutiveExpiryFrames = 0;
  String? _liveOcrPreview;
  DateTime? _suggestedExpiryDate;

  // Viewfinder pulse animation
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  /// Current state machine state
  CameraFlowState get flowState => _flowState;

  /// Current guidance level
  GuidanceLevel get guidanceLevel => _guidance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (widget.mode == ScannerMode.barcode) {
      _barcodeScanner = BarcodeScanner(formats: [BarcodeFormat.all]);
    } else {
      _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    }

    if (widget.isActive) {
      _initializeCamera();
    } else {
      _transitionTo(CameraFlowState.idle);
    }
  }

  @override
  void didUpdateWidget(ScannerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      if (widget.isActive) {
        _resumeCamera();
      } else {
        _pauseCamera();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _pauseCamera();
    } else if (state == AppLifecycleState.resumed) {
      if (widget.isActive) {
        _resumeCamera();
      }
    }
  }

  // ---------------------------------------------------------------------------
  // State Machine Transitions & Actions
  // ---------------------------------------------------------------------------

  void _transitionTo(CameraFlowState nextState) {
    if (_flowState == nextState) return;
    _debugLog('CameraFlowState transition: $_flowState -> $nextState');
    final oldState = _flowState;

    // State Exit Handlers
    _handleStateExit(oldState, nextState);

    if (mounted) {
      setState(() {
        _flowState = nextState;
      });
    } else {
      _flowState = nextState;
    }

    // State Entry Handlers
    _handleStateEntry(oldState, nextState);
  }

  void _handleStateExit(CameraFlowState oldState, CameraFlowState nextState) {
    switch (oldState) {
      case CameraFlowState.initializing:
      case CameraFlowState.initializingTakingLonger:
        if (!nextState.isInitializing) {
          _loadingTimer?.cancel();
          _loadingTimer = null;
          _initTimeoutTimer?.cancel();
          _initTimeoutTimer = null;
        }
        break;
      case CameraFlowState.scanning:
      case CameraFlowState.stabilizing:
        if (!nextState.canProcessFrames) {
          _cancelGuidanceTimers();
        }
        break;
      case CameraFlowState.detected:
        _cooldownTimer?.cancel();
        _cooldownTimer = null;
        break;
      case CameraFlowState.idle:
      case CameraFlowState.error:
        break;
    }
  }

  void _handleStateEntry(CameraFlowState oldState, CameraFlowState nextState) {
    switch (nextState) {
      case CameraFlowState.idle:
        _cancelAllTimers();
        _clearCandidateBuffers();
        _releaseCameraController();
        break;
      case CameraFlowState.initializing:
        _cancelAllTimers();
        _startInitTimers();
        break;
      case CameraFlowState.initializingTakingLonger:
        // Loading timer fired, initTimeoutTimer remains active
        break;
      case CameraFlowState.scanning:
        if (oldState == CameraFlowState.detected || oldState == CameraFlowState.idle) {
          _clearCandidateBuffers();
        }
        _guidance = GuidanceLevel.standard;
        _startGuidanceTimers();
        break;
      case CameraFlowState.stabilizing:
        // Candidate detected in 1st frame; guidance timers continue
        break;
      case CameraFlowState.detected:
        _cancelGuidanceTimers();
        break;
      case CameraFlowState.error:
        _cancelAllTimers();
        _releaseCameraController();
        break;
    }
  }

  void _cancelAllTimers() {
    _loadingTimer?.cancel();
    _loadingTimer = null;
    _initTimeoutTimer?.cancel();
    _initTimeoutTimer = null;
    _guidanceTimer?.cancel();
    _guidanceTimer = null;
    _timeoutTimer?.cancel();
    _timeoutTimer = null;
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
  }

  void _cancelGuidanceTimers() {
    _guidanceTimer?.cancel();
    _guidanceTimer = null;
    _timeoutTimer?.cancel();
    _timeoutTimer = null;
  }

  void _startInitTimers() {
    _loadingTimer?.cancel();
    _loadingTimer = Timer(const Duration(milliseconds: 3200), () {
      if (mounted && _flowState == CameraFlowState.initializing) {
        _transitionTo(CameraFlowState.initializingTakingLonger);
      }
    });

    _initTimeoutTimer?.cancel();
    _initTimeoutTimer = Timer(const Duration(seconds: 14), () {
      if (mounted && _flowState.isInitializing) {
        _transitionTo(CameraFlowState.error);
      }
    });
  }

  void _startGuidanceTimers() {
    if (!widget.isActive) return;
    _cancelGuidanceTimers();

    // After 6s with zero barcode seen, prompt to center code
    _guidanceTimer = Timer(const Duration(seconds: 6), () {
      if (mounted && _flowState.canProcessFrames && _seenCandidateCount == 0) {
        setState(() => _guidance = GuidanceLevel.noCodeSeen);
      }
    });

    // After 15s without capture, offer trouble banner (torch / manual input)
    _timeoutTimer = Timer(const Duration(seconds: 15), () {
      if (mounted && _flowState.canProcessFrames) {
        setState(() => _guidance = GuidanceLevel.trouble);
      }
    });
  }

  void _clearCandidateBuffers() {
    _lastCandidate = null;
    _consecutiveFrames = 0;
    _candidateGs1Expiry = null;
    _lastExpiryCandidate = null;
    _consecutiveExpiryFrames = 0;
    _suggestedExpiryDate = null;
    _liveOcrPreview = null;
    _seenCandidateCount = 0;
  }

  // ---------------------------------------------------------------------------
  // Camera Hardware Lifecycle
  // ---------------------------------------------------------------------------

  Future<void> _releaseCameraController() async {
    if (_controller == null) return;
    final old = _controller!;
    _controller = null;
    try {
      if (old.value.isInitialized) {
        if (old.value.isStreamingImages) {
          await old.stopImageStream();
        }
        await old.dispose();
      }
    } catch (e) {
      _debugLog('Suppressed camera release error: $e');
    }
  }

  Future<void> _initializeCamera() async {
    if (!widget.isActive) {
      _transitionTo(CameraFlowState.idle);
      return;
    }

    _transitionTo(CameraFlowState.initializing);

    try {
      // Safely dispose any previous controller before acquiring a new one
      await _releaseCameraController();

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) _transitionTo(CameraFlowState.error);
        return;
      }

      if (!mounted || !widget.isActive || _flowState.isIdle) {
        return;
      }

      // Back camera preferred
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _camera = camera;
      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );

      _controller = controller;
      await controller.initialize();

      if (!mounted || !widget.isActive || _flowState.isIdle) {
        await _releaseCameraController();
        return;
      }

      // Start detection frame stream
      await controller.startImageStream(_processCameraImage);
      _transitionTo(CameraFlowState.scanning);
    } catch (e) {
      _debugLog('Camera initialization error: $e');
      if (mounted) {
        _transitionTo(CameraFlowState.error);
      }
    }
  }

  Future<void> pauseScanner() async => _pauseCamera();

  Future<void> resumeScanner() async => _resumeCamera();

  Future<void> _pauseCamera() async {
    _transitionTo(CameraFlowState.idle);
    await _releaseCameraController();
  }

  Future<void> _resumeCamera() async {
    if (!mounted || !widget.isActive) return;
    resetScanner();
    await _initializeCamera();
  }

  /// Re-arms the scanner to detect new barcodes or expiry dates
  void resetScanner() {
    if (!mounted) return;
    _clearCandidateBuffers();
    if (_flowState == CameraFlowState.detected || _flowState == CameraFlowState.stabilizing) {
      _transitionTo(CameraFlowState.scanning);
    } else if (_flowState == CameraFlowState.scanning) {
      setState(() => _guidance = GuidanceLevel.standard);
      _startGuidanceTimers();
    }
  }

  // ---------------------------------------------------------------------------
  // Detection Pipeline
  // ---------------------------------------------------------------------------

  Future<void> _processCameraImage(CameraImage image) async {
    if (!widget.isActive || !mounted) return;
    if (!_flowState.canProcessFrames || _isProcessingFrame) return;

    final hasActiveScanner = widget.mode == ScannerMode.barcode
        ? _barcodeScanner != null
        : _textRecognizer != null;
    if (!hasActiveScanner || _camera == null) return;

    _isProcessingFrame = true;

    try {
      final inputImage = CameraImageConverter.toInputImage(
        image: image,
        camera: _camera!,
        deviceOrientation: DeviceOrientation.portraitUp,
      );

      if (inputImage == null) return;

      if (widget.mode == ScannerMode.barcode) {
        final barcodes = await _barcodeScanner!.processImage(inputImage);
        bool foundBarcodeInFrame = false;
        for (final barcode in barcodes) {
          final rawValue = barcode.rawValue;
          if (rawValue == null || rawValue.trim().isEmpty) continue;

          final gs1 = Gs1Parser.parse(rawValue);
          final gtin = gs1.gtin ?? rawValue.trim();

          if (gtin.isNotEmpty) {
            foundBarcodeInFrame = true;
            _seenCandidateCount++;
            await _handleBarcodeCandidate(gtin, gs1.expirationDate);
            break;
          }
        }

        if (!foundBarcodeInFrame && _flowState == CameraFlowState.stabilizing) {
          _transitionTo(CameraFlowState.scanning);
        }
      } else if (widget.mode == ScannerMode.expiry && _textRecognizer != null) {
        final recognizedText = await _textRecognizer!.processImage(inputImage);
        final raw = recognizedText.text.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
        final parseResult = ExpiryDateParser.parse(recognizedText.text);

        if (mounted) {
          setState(() {
            _liveOcrPreview = raw.isNotEmpty ? raw : null;
            _suggestedExpiryDate = parseResult.date;
          });
        }

        if (parseResult.date != null) {
          _debugLog('Live OCR found date: ${parseResult.date} (conf: ${parseResult.hasHighConfidence}) from: "$raw"');
          await _handleExpiryCandidate(parseResult.date!, parseResult.hasHighConfidence);
        }
      }
    } catch (_) {
      // Ignore transient per-frame exceptions
    } finally {
      _isProcessingFrame = false;
    }
  }

  Future<void> _handleBarcodeCandidate(String gtin, DateTime? expiry) async {
    if (!_flowState.canProcessFrames) return;

    if (_lastCandidate == gtin) {
      _consecutiveFrames++;
      if (_consecutiveFrames >= 2) {
        // 2-frame stability achieved (AC2.3)
        _candidateGs1Expiry = expiry;
        _transitionTo(CameraFlowState.detected);

        await FeedbackService.success();
        try {
          final scanFuture = widget.onBarcodeScanned?.call(gtin, _candidateGs1Expiry);
          if (scanFuture != null) {
            await Future.value(scanFuture).timeout(const Duration(seconds: 4), onTimeout: () {});
          }
        } finally {
          if (mounted && _flowState == CameraFlowState.detected) {
            _cooldownTimer = Timer(const Duration(milliseconds: 1200), () {
              if (mounted && _flowState == CameraFlowState.detected) {
                resetScanner();
              }
            });
          }
        }
      }
    } else {
      _lastCandidate = gtin;
      _consecutiveFrames = 1;
      if (_flowState == CameraFlowState.scanning) {
        _transitionTo(CameraFlowState.stabilizing);
      }
    }
  }

  Future<void> _handleExpiryCandidate(DateTime date, bool isHighConfidence) async {
    if (!_flowState.canProcessFrames) return;

    if (_lastExpiryCandidate == date) {
      _consecutiveExpiryFrames++;
      if (_consecutiveExpiryFrames >= 2 || isHighConfidence) {
        _transitionTo(CameraFlowState.detected);
        await FeedbackService.success();
        try {
          final scanFuture = widget.onExpiryScanned?.call(date, isHighConfidence);
          if (scanFuture != null) {
            await Future.value(scanFuture).timeout(const Duration(seconds: 4), onTimeout: () {});
          }
        } finally {
          if (mounted && _flowState == CameraFlowState.detected) {
            _cooldownTimer = Timer(const Duration(milliseconds: 1200), () {
              if (mounted && _flowState == CameraFlowState.detected) {
                resetScanner();
              }
            });
          }
        }
      }
    } else {
      _lastExpiryCandidate = date;
      _consecutiveExpiryFrames = 1;
      if (isHighConfidence) {
        _transitionTo(CameraFlowState.detected);
        await FeedbackService.success();
        try {
          final scanFuture = widget.onExpiryScanned?.call(date, true);
          if (scanFuture != null) {
            await Future.value(scanFuture).timeout(const Duration(seconds: 4), onTimeout: () {});
          }
        } finally {
          if (mounted && _flowState == CameraFlowState.detected) {
            _cooldownTimer = Timer(const Duration(milliseconds: 1200), () {
              if (mounted && _flowState == CameraFlowState.detected) {
                resetScanner();
              }
            });
          }
        }
      } else if (_flowState == CameraFlowState.scanning) {
        _transitionTo(CameraFlowState.stabilizing);
      }
    }
  }

  Future<void> _toggleTorch() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    try {
      if (_isTorchOn) {
        await _controller!.setFlashMode(FlashMode.off);
        setState(() => _isTorchOn = false);
      } else {
        await _controller!.setFlashMode(FlashMode.torch);
        setState(() => _isTorchOn = true);
      }
    } catch (_) {}
  }

  Future<void> _captureStillPhotoForOcr() async {
    if (_isProcessingFrame || _controller == null || !_controller!.value.isInitialized) return;
    _isProcessingFrame = true;

    try {
      if (_controller!.value.isStreamingImages) {
        try {
          await _controller!.stopImageStream();
        } catch (_) {}
      }
      final photo = await _controller!.takePicture();
      final inputImage = InputImage.fromFilePath(photo.path);
      final recognizedText = await _textRecognizer!.processImage(inputImage);
      final raw = recognizedText.text.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
      _debugLog('Still photo OCR raw: "$raw"');

      final result = ExpiryDateParser.parse(recognizedText.text);
      _debugLog('Still photo OCR parsed date: ${result.date}');

      if (result.date != null) {
        _transitionTo(CameraFlowState.detected);
        await FeedbackService.success();
        try {
          await widget.onExpiryScanned?.call(result.date!, result.hasHighConfidence);
        } finally {
          if (mounted && _flowState == CameraFlowState.detected) {
            _cooldownTimer = Timer(const Duration(milliseconds: 1200), () {
              if (mounted && _flowState == CameraFlowState.detected) {
                resetScanner();
              }
            });
          }
        }
      } else {
        if (mounted) {
          setState(() {
            _liveOcrPreview = raw.isNotEmpty ? raw : null;
          });
          final l10n = AppLocalizations.of(context);
          final message = raw.isEmpty ? l10n.scannerOcrNoText : l10n.scannerOcrReadText(raw);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                message,
                style: const TextStyle(fontSize: 16),
              ),
              duration: const Duration(seconds: 4),
            ),
          );
        }
        if (mounted &&
            _controller != null &&
            _controller!.value.isInitialized &&
            !_controller!.value.isStreamingImages) {
          try {
            await _controller!.startImageStream(_processCameraImage);
          } catch (_) {}
        }
      }
    } catch (e) {
      _debugLog('Error in _captureStillPhotoForOcr: $e');
      if (mounted &&
          _controller != null &&
          _controller!.value.isInitialized &&
          !_controller!.value.isStreamingImages) {
        try {
          await _controller!.startImageStream(_processCameraImage);
        } catch (_) {}
      }
    } finally {
      _isProcessingFrame = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _flowState = CameraFlowState.idle;
    _cancelAllTimers();
    _pulseController.dispose();
    _barcodeScanner?.close();
    _textRecognizer?.close();
    if (_controller != null) {
      final old = _controller;
      _controller = null;
      try {
        if (old?.value.isInitialized == true && old?.value.isStreamingImages == true) {
          old?.stopImageStream().catchError((_) {});
        }
        old?.dispose().catchError((e) {
          _debugLog('Suppressed camera dispose error: $e');
        });
      } catch (_) {}
    }
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // View Styling Helpers
  // ---------------------------------------------------------------------------

  String _buildStatusBannerText(AppLocalizations l10n) {
    switch (_flowState) {
      case CameraFlowState.detected:
        return l10n.scannerStateProcessing;
      case CameraFlowState.stabilizing:
        return l10n.scannerStateStabilizing;
      case CameraFlowState.scanning:
        switch (_guidance) {
          case GuidanceLevel.trouble:
            return _seenCandidateCount == 0
                ? l10n.scannerStateTroubleNoCode
                : l10n.scannerStateTroubleUnfocused;
          case GuidanceLevel.noCodeSeen:
            return l10n.scannerStateNoCodeSeen;
          case GuidanceLevel.standard:
            return widget.mode == ScannerMode.barcode
                ? l10n.scannerHintBarcode
                : l10n.scannerHintExpiry;
        }
      case CameraFlowState.idle:
      case CameraFlowState.initializing:
      case CameraFlowState.initializingTakingLonger:
      case CameraFlowState.error:
        return '';
    }
  }

  Color _buildStatusBannerColor() {
    switch (_flowState) {
      case CameraFlowState.detected:
        return const Color(0xFF15803D).withValues(alpha: 0.95);
      case CameraFlowState.stabilizing:
        return const Color(0xFFB45309).withValues(alpha: 0.95);
      case CameraFlowState.scanning:
        switch (_guidance) {
          case GuidanceLevel.trouble:
            return _seenCandidateCount == 0
                ? const Color(0xFF334155).withValues(alpha: 0.95)
                : Colors.amber.shade900.withValues(alpha: 0.95);
          case GuidanceLevel.noCodeSeen:
            return const Color(0xFF1E293B).withValues(alpha: 0.92);
          case GuidanceLevel.standard:
            return Colors.black.withValues(alpha: 0.75);
        }
      default:
        return Colors.black.withValues(alpha: 0.75);
    }
  }

  IconData _buildStatusBannerIcon() {
    switch (_flowState) {
      case CameraFlowState.detected:
        return Icons.check_circle_outline;
      case CameraFlowState.stabilizing:
        return Icons.center_focus_strong;
      case CameraFlowState.scanning:
        switch (_guidance) {
          case GuidanceLevel.trouble:
            return _seenCandidateCount == 0 ? Icons.crop_free : Icons.wb_incandescent_outlined;
          case GuidanceLevel.noCodeSeen:
            return Icons.info_outline;
          case GuidanceLevel.standard:
            return widget.mode == ScannerMode.barcode ? Icons.qr_code_scanner : Icons.date_range;
        }
      default:
        return widget.mode == ScannerMode.barcode ? Icons.qr_code_scanner : Icons.date_range;
    }
  }

  // ---------------------------------------------------------------------------
  // Build Methods
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (_flowState == CameraFlowState.error) {
      return _buildCameraErrorView(context, l10n, theme);
    }

    if (_flowState.isIdle || !widget.isActive) {
      return const Scaffold(
        key: ValueKey('idle_view'),
        backgroundColor: Color(0xFF0F172A),
        body: SizedBox.expand(),
      );
    }

    final isReady = _flowState.isLivePreview && _controller != null && _controller!.value.isInitialized;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      switchInCurve: Curves.easeIn,
      switchOutCurve: Curves.easeOut,
      child: isReady
          ? _buildActiveCameraView(context, l10n, theme)
          : _buildCameraLoadingView(context, l10n, theme),
    );
  }

  Widget _buildCameraLoadingView(BuildContext context, AppLocalizations l10n, ThemeData theme) {
    final isTakingLonger = _flowState == CameraFlowState.initializingTakingLonger;

    return Scaffold(
      key: const ValueKey('loading_view'),
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with accessible Back button and Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  IconButton.filledTonal(
                    iconSize: 28,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.15),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded),
                    tooltip: l10n.btnBack,
                    onPressed: widget.onManualFallback,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      widget.mode == ScannerMode.barcode
                          ? l10n.btnScanBarcode
                          : l10n.btnScanExpiry,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // Center Hero area with animated camera aperture and friendly loading feedback
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Pulsing Camera Aperture Badge
                      ScaleTransition(
                        scale: _pulseAnimation,
                        child: Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF1E293B),
                            border: Border.all(
                              color: AppTheme.primaryGreen.withValues(alpha: 0.8),
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryGreen.withValues(alpha: 0.25),
                                blurRadius: 24,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 52,
                            color: Color(0xFF4ADE80),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Smooth Circular Progress
                      const SizedBox(
                        width: 36,
                        height: 36,
                        child: CircularProgressIndicator(
                          strokeWidth: 3.5,
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF22C55E)),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Main Title
                      Text(
                        l10n.scannerLoadingTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Reassuring explanation
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          isTakingLonger
                              ? l10n.scannerLoadingTakingLonger
                              : l10n.scannerLoadingHint,
                          key: ValueKey<bool>(isTakingLonger),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isTakingLonger ? const Color(0xFFFDE68A) : const Color(0xFFCBD5E1),
                            fontSize: 16,
                            height: 1.4,
                            fontWeight: isTakingLonger ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom Manual Fallback Button (Always available, >= 56dp height)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: FilledButton.icon(
                onPressed: widget.onManualFallback,
                icon: const Icon(Icons.keyboard_outlined, size: 26),
                label: Text(
                  l10n.btnManualInput,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0F172A),
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  elevation: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraErrorView(BuildContext context, AppLocalizations l10n, ThemeData theme) {
    return Scaffold(
      key: const ValueKey('error_view'),
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onManualFallback,
        ),
        title: Text(
          widget.mode == ScannerMode.barcode
              ? l10n.btnScanBarcode
              : l10n.btnScanExpiry,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.red.shade900.withValues(alpha: 0.3),
                  border: Border.all(color: Colors.redAccent, width: 2),
                ),
                child: const Icon(Icons.videocam_off_outlined, size: 54, color: Colors.redAccent),
              ),
              const SizedBox(height: 24),
              Text(
                l10n.scannerErrorTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.scannerErrorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  color: Color(0xFFCBD5E1),
                  height: 1.4,
                ),
              ),
              const Spacer(),
              // Retry Button
              OutlinedButton.icon(
                onPressed: _initializeCamera,
                icon: const Icon(Icons.refresh_rounded, size: 24),
                label: Text(l10n.btnRetry, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54, width: 2),
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
              ),
              const SizedBox(height: 12),
              // Manual Fallback
              FilledButton.icon(
                onPressed: widget.onManualFallback,
                icon: const Icon(Icons.keyboard_outlined, size: 24),
                label: Text(l10n.btnManualInput, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0F172A),
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveCameraView(BuildContext context, AppLocalizations l10n, ThemeData theme) {
    final isDetected = _flowState == CameraFlowState.detected;
    final isStabilizing = _flowState == CameraFlowState.stabilizing;

    final controller = _controller;
    final canPreview = controller != null && controller.value.isInitialized;

    return Scaffold(
      key: const ValueKey('active_camera_view'),
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Camera preview safely guarded against null/disposed controller
          if (canPreview)
            CameraPreview(controller)
          else
            const ColoredBox(color: Colors.black),

          // 2. Darkened overlay with clear viewfinder cutout
          ColorFiltered(
            colorFilter: ColorFilter.mode(
              Colors.black.withValues(alpha: 0.55),
              BlendMode.srcOut,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.black,
                    backgroundBlendMode: BlendMode.dstOut,
                  ),
                ),
                Center(
                  child: Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // 3. Pulsing viewfinder target frame with Terracotta Solar AR corner brackets
          Center(
            child: ScaleTransition(
              scale: _pulseAnimation,
              child: SizedBox(
                width: 280,
                height: 280,
                child: CustomPaint(
                  foregroundPainter: _ViewfinderCornersPainter(
                    color: isDetected
                        ? AppTheme.accentCoral
                        : isStabilizing
                            ? const Color(0xFFF59E0B)
                            : AppTheme.accentCoral.withValues(alpha: 0.9),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                      boxShadow: isDetected
                          ? [
                              BoxShadow(
                                color: AppTheme.accentCoral.withValues(alpha: 0.45),
                                blurRadius: 20,
                                spreadRadius: 4,
                              ),
                            ]
                          : isStabilizing
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                                    blurRadius: 16,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 3a. In-viewfinder status badge when detected or stabilizing
          if (isDetected || isStabilizing)
            Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 250),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.carbonBlack.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDetected ? AppTheme.accentCoral : const Color(0xFFF59E0B),
                    width: 1.8,
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0x66000000), blurRadius: 14, spreadRadius: 1),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isDetected ? AppTheme.accentCoral : const Color(0xFFF59E0B),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isDetected) ...[
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _lastCandidate != null ? 'Código: $_lastCandidate' : 'Processando...',
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ] else ...[
                      const Icon(Icons.center_focus_strong, color: Colors.white, size: 18),
                      const SizedBox(width: 6),
                      const Flexible(
                        child: Text(
                          'Focalizando...',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

          // 3b. Live OCR text pill / Expiry candidate banner
          if (widget.mode == ScannerMode.expiry)
            Positioned(
              left: 20,
              right: 20,
              top: (MediaQuery.of(context).size.height / 2) + 155,
              child: Center(
                child: _suggestedExpiryDate != null
                    ? GestureDetector(
                        onTap: () async {
                          _transitionTo(CameraFlowState.detected);
                          await FeedbackService.success();
                          try {
                            await widget.onExpiryScanned?.call(_suggestedExpiryDate!, false);
                          } finally {
                            if (mounted && _flowState == CameraFlowState.detected) {
                              _cooldownTimer = Timer(const Duration(milliseconds: 1200), () {
                                if (mounted && _flowState == CameraFlowState.detected) {
                                  resetScanner();
                                }
                              });
                            }
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.green.shade700.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8)],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.check_circle, color: Colors.white, size: 22),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Data: ${DateFormat('dd/MM/yyyy').format(_suggestedExpiryDate!)} (Toque para usar)',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _liveOcrPreview != null ? Icons.visibility : Icons.center_focus_strong,
                              color: _liveOcrPreview != null ? Colors.amberAccent : Colors.white70,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                _liveOcrPreview != null
                                    ? 'Lendo: "${_liveOcrPreview!.length > 35 ? '${_liveOcrPreview!.substring(0, 35)}...' : _liveOcrPreview}"'
                                    : 'Mantenha a garrafa a ~30 cm para focar',
                                style: TextStyle(
                                  color: _liveOcrPreview != null ? Colors.amberAccent : Colors.white70,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),

          // 4. Top guidance banner & Torch button
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton.filledTonal(
                        iconSize: 28,
                        icon: const Icon(Icons.close),
                        onPressed: widget.onManualFallback,
                      ),
                      IconButton.filledTonal(
                        iconSize: 28,
                        icon: Icon(_isTorchOn ? Icons.flash_on : Icons.flash_off),
                        onPressed: _toggleTorch,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width - 32,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: _buildStatusBannerColor(),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDetected
                              ? const Color(0xFF4ADE80)
                              : isStabilizing
                                  ? const Color(0xFFFBBF24)
                                  : Colors.white24,
                          width: (isDetected || isStabilizing) ? 1.5 : 1.0,
                        ),
                        boxShadow: const [
                          BoxShadow(color: Colors.black45, blurRadius: 8, spreadRadius: 1),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _buildStatusBannerIcon(),
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _buildStatusBannerText(l10n),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 5. Bottom action buttons (AC2.2 / AC3.1)
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.mode == ScannerMode.expiry) ...[
                      FilledButton.icon(
                        onPressed: _captureStillPhotoForOcr,
                        icon: const Icon(Icons.camera_alt, size: 28),
                        label: const Text(
                          'Tirar foto da validade',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(60),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          elevation: 4,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    FilledButton.icon(
                      onPressed: widget.onManualFallback,
                      icon: const Icon(Icons.keyboard, size: 26),
                      label: Text(
                        l10n.btnManualInput,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        elevation: 4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewfinderCornersPainter extends CustomPainter {
  final Color color;
  static const double cornerLength = 28.0;
  static const double strokeWidth = 3.5;
  static const double cornerRadius = 24.0;

  const _ViewfinderCornersPainter({
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;
    const r = cornerRadius;
    const l = cornerLength;

    // Top-left corner
    final pathTL = Path()
      ..moveTo(0, r + l)
      ..lineTo(0, r)
      ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
      ..lineTo(r + l, 0);
    canvas.drawPath(pathTL, paint);

    // Top-right corner
    final pathTR = Path()
      ..moveTo(w - (r + l), 0)
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: const Radius.circular(r))
      ..lineTo(w, r + l);
    canvas.drawPath(pathTR, paint);

    // Bottom-left corner
    final pathBL = Path()
      ..moveTo(0, h - (r + l))
      ..lineTo(0, h - r)
      ..arcToPoint(Offset(r, h), radius: const Radius.circular(r))
      ..lineTo(r + l, h);
    canvas.drawPath(pathBL, paint);

    // Bottom-right corner
    final pathBR = Path()
      ..moveTo(w - (r + l), h)
      ..lineTo(w - r, h)
      ..arcToPoint(Offset(w, h - r), radius: const Radius.circular(r))
      ..lineTo(w, h - (r + l));
    canvas.drawPath(pathBR, paint);
  }

  @override
  bool shouldRepaint(_ViewfinderCornersPainter oldDelegate) => color != oldDelegate.color;
}

/// Camera / OCR tracing is chatty (every state change, raw OCR text), so it
/// is kept out of release builds.
void _debugLog(String message) {
  if (kDebugMode) debugPrint(message);
}
