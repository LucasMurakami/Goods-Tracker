import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';

import '../../../core/db/database.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../pantry/presentation/pantry_providers.dart';
import '../data/family_api_client.dart';
import '../data/family_sync_service.dart';

class FamilyJoinScreen extends ConsumerStatefulWidget {
  const FamilyJoinScreen({super.key});

  @override
  ConsumerState<FamilyJoinScreen> createState() => _FamilyJoinScreenState();
}

class _FamilyJoinScreenState extends ConsumerState<FamilyJoinScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();

  bool _isJoining = false;
  bool _showScanner = false;
  String? _errorMessage;

  CameraController? _cameraController;
  BarcodeScanner? _barcodeScanner;
  bool _isProcessingFrame = false;

  @override
  void dispose() {
    _stopScanner();
    _codeController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _startScanner() async {
    setState(() {
      _showScanner = true;
      _errorMessage = null;
    });
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _showScanner = false;
          _errorMessage = 'Nenhuma câmera disponível neste aparelho.';
        });
        return;
      }
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      _barcodeScanner = BarcodeScanner(formats: [BarcodeFormat.qrCode]);
      final controller = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      _cameraController = controller;
      await controller.initialize();
      if (!mounted) return;
      setState(() {});
      await controller.startImageStream(_onCameraImage);
    } catch (_) {
      if (mounted) {
        setState(() {
          _showScanner = false;
          _errorMessage =
              'Não foi possível abrir a câmera. Digite o código manualmente.';
        });
      }
    }
  }

  Future<void> _stopScanner() async {
    final controller = _cameraController;
    _cameraController = null;
    if (controller != null) {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
      await controller.dispose();
    }
    await _barcodeScanner?.close();
    _barcodeScanner = null;
  }

  Future<void> _onCameraImage(CameraImage image) async {
    if (_isProcessingFrame || _barcodeScanner == null || _cameraController == null) {
      return;
    }
    _isProcessingFrame = true;
    try {
      final camera = _cameraController!.description;
      final rotation =
          InputImageRotationValue.fromRawValue(camera.sensorOrientation) ??
              InputImageRotation.rotation0deg;
      final rawFormat = image.format.raw;
      if (rawFormat is! int) return;
      final format = InputImageFormatValue.fromRawValue(rawFormat);
      if (format == null || image.planes.isEmpty) return;

      final inputImage = InputImage.fromBytes(
        bytes: image.planes.first.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: format,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );
      final barcodes = await _barcodeScanner!.processImage(inputImage);
      for (final barcode in barcodes) {
        final raw = barcode.rawValue?.trim();
        if (raw != null && raw.isNotEmpty) {
          _codeController.text = raw;
          await _stopScanner();
          if (mounted) {
            setState(() => _showScanner = false);
          }
          break;
        }
      }
    } catch (_) {
      // Ignore single frame errors
    } finally {
      _isProcessingFrame = false;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isJoining = true;
      _errorMessage = null;
    });

    try {
      final api = ref.read(familyApiClientProvider);
      final res = await api.joinFamily(
        inviteCode: _codeController.text.trim(),
        displayName: _nameController.text.trim(),
      );

      final db = ref.read(databaseProvider);
      await db.into(db.pantries).insertOnConflictUpdate(
            PantriesCompanion(
              id: Value(res.familyId),
              name: Value(res.familyName),
              memberId: Value(res.memberId),
              memberName: Value(res.displayName),
              sessionToken: Value(res.sessionToken),
              lastSyncCursor: const Value(0),
            ),
          );

      ref.read(activePantryProvider.notifier).setPantry(res.familyId);
      await ref.read(familySyncServiceProvider).syncNow(force: true);

      if (!mounted) return;
      context.go('/pantry');
    } on FamilyApiException catch (e) {
      String msg = e.message;
      if (e.isFamilyFull) {
        msg = 'Esta família já atingiu o limite de 5 moradores.';
      } else if (e.isInviteExpired) {
        msg = 'Este código de convite expirou. Peça um novo código ao morador.';
      } else if (e.isInvalidInvite) {
        msg = 'Código de convite não encontrado. Confira e tente novamente.';
      }
      setState(() => _errorMessage = msg);
    } catch (_) {
      setState(() {
        _errorMessage =
            'Não foi possível entrar na família. Verifique sua internet e tente novamente.';
      });
    } finally {
      if (mounted) {
        setState(() => _isJoining = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackRoute: '/pantry'),
        title: const Text('Entrar em uma Família'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_showScanner &&
                    _cameraController != null &&
                    _cameraController!.value.isInitialized) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 240,
                      child: CameraPreview(_cameraController!),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      onPressed: () async {
                        await _stopScanner();
                        if (mounted) setState(() => _showScanner = false);
                      },
                      child: const Text('Fechar câmera'),
                    ),
                  ),
                  const SizedBox(height: 16),
                ] else ...[
                  SizedBox(
                    height: 56,
                    child: OutlinedButton.icon(
                      onPressed: _isJoining ? null : _startScanner,
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text(
                        'Ler QR Code do convite',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Código de convite',
                    hintText: 'Ex.: ABC123',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Digite ou leia o código de convite';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Seu nome',
                    hintText: 'Ex.: João',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Digite seu nome';
                    }
                    return null;
                  },
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  height: 56,
                  child: FilledButton.icon(
                    onPressed: _isJoining ? null : _submit,
                    icon: _isJoining
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.login),
                    label: Text(
                      _isJoining ? 'Entrando...' : 'Entrar na Família',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
