import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/features/scanner/barcode/gs1_parser.dart';
import 'package:dispensa_livre/features/scanner/camera/camera_image_converter.dart';
import 'package:dispensa_livre/features/scanner/presentation/camera_flow_state.dart';

export 'package:dispensa_livre/features/scanner/presentation/camera_flow_state.dart';


/// The Android camera plugin (CameraX) keeps ONE camera session for the whole
/// app: disposing any controller unbinds whatever camera is running and
/// clears its frame analyzer, even one another screen has just opened.
///
/// Three screens scan (the Adicionar tab, the expiry step, the receipt QR).
/// The screen being closed releases its camera only after its page
/// transition, when the screen underneath has already restarted its own: that
/// late release silently stopped the tab's frames, so product barcodes were
/// never read again while the receipt screen (opened fresh) still worked.
///
/// Camera starts and stops therefore run one at a time, and the scanner
/// holding the session is remembered, so a release that cuts it off hands the
/// camera straight back to it.
class _CameraArbiter {
  _CameraArbiter._();

  static Future<void> _tail = Future<void>.value();

  /// The scanner whose camera session is currently bound.
  static ScannerViewState? holder;

  static Future<T> serialize<T>(Future<T> Function() op) {
    final result = _tail.then((_) => op());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// Disposes [controller], which belongs to [owner].
  static Future<void> release(CameraController controller, ScannerViewState owner) {
    return serialize(() async {
      final cutOff = holder != null && !identical(holder, owner) ? holder : null;
      if (identical(holder, owner)) holder = null;
      try {
        if (controller.value.isInitialized && controller.value.isStreamingImages) {
          await controller.stopImageStream();
        }
        await controller.dispose();
      } catch (e) {
        _debugLog('Suppressed camera release error: $e');
      }
      // This dispose just unbound another scanner's live session: restart it
      // (outside the queue, which is still running this release).
      if (cutOff != null) scheduleMicrotask(cutOff._restartAfterSessionLost);
    });
  }
}

class ScannerView extends StatefulWidget {
  final bool isActive;
  final FutureOr<void> Function(String barcode, DateTime? gs1ExpiryDate)? onBarcodeScanned;
  final VoidCallback onManualFallback;

  /// Leaves the scanner (close / back). Defaults to [onManualFallback].
  final VoidCallback? onClose;

  /// Overrides for reusing the barcode scanner for other codes (the receipt
  /// QR code): screen title, guidance line and the fallback button.
  final String? title;
  final String? hint;
  final String? manualLabel;
  final IconData? manualIcon;

  /// Extra buttons shown above the fallback button.
  final List<Widget> extraActions;

  const ScannerView({
    super.key,
    this.isActive = true,
    this.onBarcodeScanned,
    required this.onManualFallback,
    this.onClose,
    this.title,
    this.hint,
    this.manualLabel,
    this.manualIcon,
    this.extraActions = const [],
  });

  @override
  State<ScannerView> createState() => ScannerViewState();
}

class ScannerViewState extends State<ScannerView> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  CameraController? _controller;

  /// Bumped on every camera start/stop, so a slow start that finishes after
  /// the scanner was paused (or restarted) knows it is stale and lets go.
  int _cameraGeneration = 0;
  BarcodeScanner? _barcodeScanner;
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

    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);

    _pulseAnimation = Tween<double>(
      begin: 0.96,
      end: 1.04,
    ).animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));

    // Product codes (EAN/UPC, GS1-128 and GS1 DataMatrix on some packs)
      // and the receipt QR code. ITF and UPC-E are left out: on supermarket
      // packs they mostly show up as misreads of an EAN-13.
      _barcodeScanner = BarcodeScanner(
        formats: const [
          BarcodeFormat.ean13,
          BarcodeFormat.ean8,
          BarcodeFormat.upca,
          BarcodeFormat.code128,
          BarcodeFormat.dataMatrix,
          BarcodeFormat.qrCode,
        ],
      );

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
    _seenCandidateCount = 0;
  }

  // ---------------------------------------------------------------------------
  // Camera Hardware Lifecycle
  // ---------------------------------------------------------------------------

  Future<void> _releaseCameraController() async {
    _cameraGeneration++;
    if (_controller == null) return;
    final old = _controller!;
    _controller = null;
    // Dispose even a controller that is still starting: otherwise it keeps
    // holding the camera and every later start fails.
    await _CameraArbiter.release(old, this);
  }

  /// Another screen's late release unbound our camera: the preview froze and
  /// frames stopped arriving. Start it again if we are still on screen.
  void _restartAfterSessionLost() {
    if (!mounted || !widget.isActive || _flowState.isIdle) return;
    _debugLog('Camera session lost to another screen; restarting');
    _initializeCamera();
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
      final generation = _cameraGeneration;
      bool stale() => !mounted || !widget.isActive || _flowState.isIdle || generation != _cameraGeneration;

      // Runs in the camera queue: no other scanner starts or stops meanwhile.
      // Nothing in here may await the queue again (it would wait on itself).
      final started = await _CameraArbiter.serialize<bool>(() async {
        if (stale()) return false;
        final cameras = await availableCameras();
        if (cameras.isEmpty) throw CameraException('noCamera', 'No camera available');
        if (stale()) return false;

        // Back camera preferred
        final camera = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        );

        _camera = camera;
        final controller = CameraController(
          camera,
          // 1080p for barcodes: thin EAN bars need the pixels, and it lets the
          // product be held farther away, where the lens can focus.
          ResolutionPreset.veryHigh,
          enableAudio: false,
          imageFormatGroup: ImageFormatGroup.nv21,
        );

        _controller = controller;
        await controller.initialize();

        if (stale()) {
          // Paused or restarted while the camera was starting.
          if (identical(_controller, controller)) _controller = null;
          await controller.dispose();
          return false;
        }

        // Start detection frame stream
        await controller.startImageStream(_processCameraImage);
        _CameraArbiter.holder = this;
        return true;
      });

      if (started && !stale()) _transitionTo(CameraFlowState.scanning);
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

    if (_barcodeScanner == null || _camera == null) return;

    _isProcessingFrame = true;

    try {
      final inputImage = CameraImageConverter.toInputImage(
        image: image,
        camera: _camera!,
        deviceOrientation: DeviceOrientation.portraitUp,
      );

      if (inputImage == null) return;

      final barcodes = await _barcodeScanner!.processImage(inputImage);
      bool foundBarcodeInFrame = false;
      for (final barcode in barcodes) {
        final rawValue = barcode.rawValue;
        if (rawValue == null || rawValue.trim().isEmpty) continue;

        // Products: only a GTIN with a correct check digit. A blurry or
        // tilted EAN-13 sometimes decodes as a fragment of another format;
        // taking that opened the form with a wrong code. QR codes (the
        // receipt link) pass through as they are.
        final code =
            Gs1Parser.productCode(rawValue) ?? (barcode.format == BarcodeFormat.qrCode ? rawValue.trim() : null);
        _logRead(barcode.format, rawValue, accepted: code != null);
        if (code == null) continue;

        foundBarcodeInFrame = true;
        _seenCandidateCount++;
        await _handleBarcodeCandidate(code, Gs1Parser.parse(rawValue).expirationDate);
        break;
      }

      if (!foundBarcodeInFrame && _flowState == CameraFlowState.stabilizing) {
        _transitionTo(CameraFlowState.scanning);
      }
    } catch (e) {
      // One bad frame must not stop the scanner, but say why it failed.
      if ('$e' != _lastFrameError) debugPrint('Scanner: frame error $e');
      _lastFrameError = '$e';
    } finally {
      _isProcessingFrame = false;
    }
  }

  String? _lastLoggedRead;
  String? _lastFrameError;

  /// One line per distinct code seen, also in release builds, so a phone that
  /// "doesn't read" can be diagnosed from `adb logcat -s flutter`.
  void _logRead(BarcodeFormat format, String raw, {required bool accepted}) {
    final line = '${format.name} ${raw.length > 60 ? '${raw.substring(0, 60)}…' : raw}';
    if (line == _lastLoggedRead) return;
    _lastLoggedRead = line;
    debugPrint('Scanner: read $line ${accepted ? '(ok)' : '(ignored: not a valid product code)'}');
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
          // Wait for the screen to finish with this code (lookup, then the
          // form). Re-arming earlier read the same package again behind it.
          await widget.onBarcodeScanned?.call(gtin, _candidateGs1Expiry);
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

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _flowState = CameraFlowState.idle;
    _cancelAllTimers();
    _pulseController.dispose();
    _barcodeScanner?.close();
    final old = _controller;
    _controller = null;
    _cameraGeneration++;
    if (old != null) {
      // Through the queue: if another scanner opened meanwhile, it gets its
      // camera back after this release.
      unawaited(_CameraArbiter.release(old, this));
    } else if (identical(_CameraArbiter.holder, this)) {
      _CameraArbiter.holder = null;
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
            return _seenCandidateCount == 0 ? l10n.scannerStateTroubleNoCode : l10n.scannerStateTroubleUnfocused;
          case GuidanceLevel.noCodeSeen:
            return l10n.scannerStateNoCodeSeen;
          case GuidanceLevel.standard:
            return widget.hint ??
                l10n.scannerHintBarcode;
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
            return Icons.qr_code_scanner;
        }
      default:
        return Icons.qr_code_scanner;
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
      return const Scaffold(key: ValueKey('idle_view'), backgroundColor: Color(0xFF0F172A), body: SizedBox.expand());
    }

    final isReady = _flowState.isLivePreview && _controller != null && _controller!.value.isInitialized;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      switchInCurve: Curves.easeIn,
      switchOutCurve: Curves.easeOut,
      child: isReady ? _buildActiveCameraView(context, l10n, theme) : _buildCameraLoadingView(context, l10n, theme),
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
                    onPressed: widget.onClose ?? widget.onManualFallback,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      widget.title ?? l10n.btnScanBarcode,
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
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
                            border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.8), width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryGreen.withValues(alpha: 0.25),
                                blurRadius: 24,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.camera_alt_rounded, size: 52, color: Color(0xFF4ADE80)),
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
                          isTakingLonger ? l10n.scannerLoadingTakingLonger : l10n.scannerLoadingHint,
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

            for (final action in widget.extraActions)
              Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: action),
            // Bottom Manual Fallback Button (Always available, >= 56dp height)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: FilledButton.icon(
                onPressed: widget.onManualFallback,
                icon: Icon(widget.manualIcon ?? Icons.keyboard_outlined, size: 26),
                label: Text(
                  widget.manualLabel ?? l10n.btnManualInput,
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
          tooltip: l10n.btnBack,
          onPressed: widget.onClose ?? widget.onManualFallback,
        ),
        title: Text(
          widget.title ?? l10n.btnScanBarcode,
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
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.scannerErrorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: Color(0xFFCBD5E1), height: 1.4),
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
                icon: Icon(widget.manualIcon ?? Icons.keyboard_outlined, size: 24),
                label: Text(
                  widget.manualLabel ?? l10n.btnManualInput,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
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
          if (canPreview) CameraPreview(controller) else const ColoredBox(color: Colors.black),

          // 2. Darkened overlay with clear viewfinder cutout
          ColorFiltered(
            colorFilter: ColorFilter.mode(Colors.black.withValues(alpha: 0.55), BlendMode.srcOut),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  decoration: const BoxDecoration(color: Colors.black, backgroundBlendMode: BlendMode.dstOut),
                ),
                Center(
                  child: Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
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
                      border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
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
                  border: Border.all(color: isDetected ? AppTheme.accentCoral : const Color(0xFFF59E0B), width: 1.8),
                  boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 14, spreadRadius: 1)],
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
                        tooltip: l10n.btnBack,
                        onPressed: widget.onClose ?? widget.onManualFallback,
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
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width - 32),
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
                        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8, spreadRadius: 1)],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(_buildStatusBannerIcon(), color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _buildStatusBannerText(l10n),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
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
                    for (final action in widget.extraActions) ...[action, const SizedBox(height: 12)],
                    FilledButton.icon(
                      onPressed: widget.onManualFallback,
                      icon: Icon(widget.manualIcon ?? Icons.keyboard_outlined, size: 26),
                      label: Text(
                        widget.manualLabel ?? l10n.btnManualInput,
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

  const _ViewfinderCornersPainter({required this.color});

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

/// Camera tracing is chatty (every state change), so it
/// is kept out of release builds.
void _debugLog(String message) {
  if (kDebugMode) debugPrint(message);
}
