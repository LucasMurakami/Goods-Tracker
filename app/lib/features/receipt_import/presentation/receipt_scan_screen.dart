import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/app/router.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/app_back_button.dart';
import 'package:dispensa_livre/features/receipt_import/domain/nfce_qr_code.dart';
import 'package:dispensa_livre/features/receipt_import/presentation/receipt_import_controller.dart';
import 'package:dispensa_livre/features/scanner/presentation/scanner_view.dart';

/// Hub screen for importing a receipt or NF-e without opening the camera
/// until the user explicitly chooses the QR Code scanner.
class ReceiptImportHomeScreen extends ConsumerStatefulWidget {
  const ReceiptImportHomeScreen({super.key});

  @override
  ConsumerState<ReceiptImportHomeScreen> createState() => _ReceiptImportHomeScreenState();
}

class _ReceiptImportHomeScreenState extends ConsumerState<ReceiptImportHomeScreen> {
  Future<void> _pickNfeFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'xml'],
      );
      if (files.isEmpty || !mounted) return;
      final picked = files.first;
      final bytes = picked.path != null ? await File(picked.path!).readAsBytes() : null;
      if (bytes == null || !mounted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Não foi possível ler o arquivo selecionado.')),
          );
        }
        return;
      }
      unawaited(
        ref.read(receiptImportControllerProvider.notifier).loadFromDocumentBytes(
              bytes: bytes,
              fileName: picked.name,
            ),
      );
      await context.push('/add/receipt/review');
    } catch (e) {
      debugPrint('ReceiptImportHomeScreen._pickNfeFile error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível abrir o seletor de arquivos.')),
        );
      }
    }
  }

  Future<void> _pasteLink() async {
    final qr = await showModalBottomSheet<NfceQrCode>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _PasteLinkSheet(),
    );
    if (qr != null && mounted) {
      unawaited(ref.read(receiptImportControllerProvider.notifier).load(qr));
      await context.push('/add/receipt/review');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.receiptEntryTitle),
        leading: const AppBackButton(fallbackRoute: '/add'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          Text(
            'Como você quer importar?',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Escolha um arquivo PDF/XML do DANFE ou leia o QR Code do cupom.',
            style: TextStyle(fontSize: 16, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _pickNfeFile,
            icon: const Icon(Icons.upload_file_rounded, size: 28),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Importar arquivo PDF ou XML',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Para DANFE (PDF) ou XML baixado do e-mail, WhatsApp ou loja',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
                  ),
                ],
              ),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.brandRed,
              foregroundColor: Colors.white,
              alignment: Alignment.centerLeft,
              minimumSize: const Size.fromHeight(72),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => context.push('/add/receipt/scan'),
            icon: const Icon(Icons.qr_code_scanner_rounded, size: 28),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ler QR Code do cupom',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Aponte a câmera para o QR Code no fim da nota',
                    style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.textPrimary,
              alignment: Alignment.centerLeft,
              minimumSize: const Size.fromHeight(72),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              side: const BorderSide(color: AppTheme.borderHairline, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _pasteLink,
            icon: const Icon(Icons.link_rounded, size: 24),
            label: Text(
              l10n.receiptPasteLink,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.textPrimary,
              minimumSize: const Size.fromHeight(56),
              side: const BorderSide(color: AppTheme.borderHairline, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Camera pointed at the QR code at the bottom of a store receipt. Anything
/// that is not a receipt QR code keeps the camera open with a plain-language
/// explanation; a receipt opens the review list.
class ReceiptScanScreen extends ConsumerStatefulWidget {
  const ReceiptScanScreen({super.key});

  @override
  ConsumerState<ReceiptScanScreen> createState() => _ReceiptScanScreenState();
}

class _ReceiptScanScreenState extends ConsumerState<ReceiptScanScreen> with RouteAware {
  final GlobalKey<ScannerViewState> _scannerKey = GlobalKey<ScannerViewState>();
  bool _isRouteTop = true;
  bool _showWrongCode = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) rootRouteObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    rootRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPushNext() {
    if (mounted) setState(() => _isRouteTop = false);
  }

  @override
  void didPopNext() {
    if (mounted) {
      setState(() => _isRouteTop = true);
      _scannerKey.currentState?.resetScanner();
    }
  }

  Future<void> _open(NfceQrCode qr) async {
    setState(() => _showWrongCode = false);
    unawaited(ref.read(receiptImportControllerProvider.notifier).load(qr));
    await context.push('/add/receipt/review');
  }

  void _onScanned(String raw, DateTime? _) {
    final qr = NfceQrCode.tryParse(raw);
    if (qr == null) {
      // The same wrong code stays in view: buzz once, keep the banner up.
      if (!_showWrongCode) FeedbackService.warning();
      setState(() => _showWrongCode = true);
      return;
    }
    _open(qr);
  }

  Future<void> _pasteLink() async {
    final qr = await showModalBottomSheet<NfceQrCode>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _PasteLinkSheet(),
    );
    if (qr != null && mounted) await _open(qr);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          ScannerView(
            key: _scannerKey,
            isActive: _isRouteTop,
            title: l10n.receiptEntryTitle,
            hint: l10n.receiptScanHint,
            manualLabel: l10n.receiptPasteLink,
            manualIcon: Icons.link_rounded,
            onBarcodeScanned: _onScanned,
            onManualFallback: _pasteLink,
            onClose: () => AppBackButton.goBack(context, fallbackRoute: '/add/receipt'),
          ),
          if (_showWrongCode)
            Positioned(
              left: 16,
              right: 16,
              top: MediaQuery.paddingOf(context).top + 132,
              child: _WrongCodeBanner(
                message: l10n.receiptNotAReceipt,
                onDismiss: () => setState(() => _showWrongCode = false),
              ),
            ),
        ],
      ),
    );
  }
}

class _WrongCodeBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _WrongCodeBanner({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Material(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        elevation: 6,
        shadowColor: Colors.black54,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
          child: Row(
            children: [
              const Icon(Icons.receipt_long_rounded, color: AppTheme.statusUrgent, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                    height: 1.3,
                  ),
                ),
              ),
              IconButton(
                onPressed: onDismiss,
                tooltip: AppLocalizations.of(context).btnClose,
                icon: const Icon(Icons.close_rounded),
                style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasteLinkSheet extends StatefulWidget {
  const _PasteLinkSheet();

  @override
  State<_PasteLinkSheet> createState() => _PasteLinkSheetState();
}

class _PasteLinkSheetState extends State<_PasteLinkSheet> {
  final _controller = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      _controller.text = text;
      setState(() => _invalid = false);
    }
  }

  void _submit() {
    final qr = NfceQrCode.tryParse(_controller.text);
    if (qr == null) {
      FeedbackService.warning();
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context, qr);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.receiptPasteTitle,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.receiptPasteSubtitle,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 16,
                  color: AppTheme.textSecondary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                keyboardType: TextInputType.url,
                autocorrect: false,
                maxLines: 3,
                minLines: 1,
                onChanged: (_) {
                  if (_invalid) setState(() => _invalid = false);
                },
                onSubmitted: (_) => _submit(),
                style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 16, color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  hintText: l10n.receiptPasteHint,
                  errorText: _invalid ? l10n.receiptPasteInvalid : null,
                  errorMaxLines: 3,
                  suffixIcon: IconButton(
                    tooltip: l10n.receiptPasteLink,
                    icon: const Icon(Icons.content_paste_rounded),
                    onPressed: _pasteFromClipboard,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.search_rounded),
                label: Text(l10n.receiptPasteSubmit),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
