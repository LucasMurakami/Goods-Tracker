import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/core/widgets/big_date_picker.dart';
import 'package:dispensa_livre/core/widgets/expiry_display.dart';
import 'package:dispensa_livre/core/widgets/step_scaffold.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';
import 'package:dispensa_livre/features/scanner/presentation/scanner_view.dart';

/// Step 2 of the add flow: "Quando vence?" (spec US3).
///
/// Camera first (read the printed date), with a keyboard-free fallback:
/// big day / month / year pickers plus quick shortcuts (AC3.4) and a
/// "sem validade" option. The Continuar button is always visible; until a
/// date is chosen it is disabled with a one-line hint.
class StepExpiryScreen extends ConsumerStatefulWidget {
  const StepExpiryScreen({super.key});

  @override
  ConsumerState<StepExpiryScreen> createState() => _StepExpiryScreenState();
}

class _StepExpiryScreenState extends ConsumerState<StepExpiryScreen> {
  DateTime? _selectedDate;
  bool _noExpiry = false;
  bool _isScanning = false;
  bool _isUnclear = false;
  bool _fromCamera = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = ref.read(addProductControllerProvider).expirationDate;
  }

  void _choose(DateTime date, {bool fromCamera = false, bool unclear = false}) {
    setState(() {
      _selectedDate = DateTime(date.year, date.month, date.day);
      _noExpiry = false;
      _fromCamera = fromCamera;
      _isUnclear = unclear;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider).now();
    final today = DateTime(now.year, now.month, now.day);

    // Reset date selection if batch was reset (e.g. from "Salvar e adicionar outra data")
    ref.listen(
      addProductControllerProvider.select((d) => d.expirationDate),
      (prev, next) {
        if (next == null && _selectedDate != null) {
          setState(() {
            _selectedDate = null;
            _noExpiry = false;
            _isUnclear = false;
            _fromCamera = false;
          });
        }
      },
    );

    if (_isScanning) {
      return ScannerView(
        mode: ScannerMode.expiry,
        onExpiryScanned: (date, isHighConfidence) {
          FeedbackService.success();
          _choose(date, fromCamera: true, unclear: !isHighConfidence);
          setState(() => _isScanning = false);
        },
        onManualFallback: () {
          setState(() => _isScanning = false);
        },
      );
    }

    final hasChoice = _selectedDate != null || _noExpiry;

    return StepScaffold(
      title: l10n.stepExpiryTitle,
      subtitle: l10n.stepExpirySubtitle,
      step: 2,
      fallbackRoute: '/add/info',
      onClose: () {
        ref.read(addProductControllerProvider.notifier).reset();
        context.go('/pantry');
      },
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          final draft = ref.read(addProductControllerProvider);
          if (draft.name.trim().isNotEmpty) {
            context.go('/add/info');
          } else {
            context.go('/add');
          }
        }
      },
      onPrimaryAction: hasChoice
          ? () {
              ref.read(addProductControllerProvider.notifier).setExpirationDate(
                    _noExpiry ? null : _selectedDate,
                  );
              context.push('/add/details');
            }
          : null,
      primaryActionLabel: l10n.btnContinue,
      primaryActionHint: l10n.stepExpiryHint,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Camera path first (constitution II).
          OutlinedButton.icon(
            onPressed: () => setState(() => _isScanning = true),
            icon: const Icon(Icons.photo_camera_outlined, size: 26),
            label: Text(
              l10n.btnScanExpiry,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(60),
              foregroundColor: AppTheme.carbonBlack,
              side: const BorderSide(color: AppTheme.carbonBlack, width: 2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 16),

          // What the camera read (AC3.3): sure → confirm, unsure → please check.
          if (_fromCamera && _selectedDate != null && !_noExpiry)
            _Banner(
              text: _isUnclear ? l10n.stepExpiryUnclear : l10n.stepExpiryScanned,
              icon: _isUnclear ? Icons.help_outline_rounded : Icons.photo_camera_rounded,
              color: _isUnclear ? AppTheme.statusAttention : AppTheme.statusOk,
              background: _isUnclear ? AppTheme.statusAttentionBg : AppTheme.statusOkBg,
            ),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _selectedDate != null && !_noExpiry ? AppTheme.carbonBlack : AppTheme.borderHairline,
                width: _selectedDate != null && !_noExpiry ? 2 : 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.datePickerChoose,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                BigDatePicker(
                  value: _selectedDate ?? today,
                  isPlaceholder: _selectedDate == null,
                  enabled: !_noExpiry,
                  firstYear: today.year - 1,
                  lastYear: today.year + 10,
                  onChanged: (d) => _choose(d),
                ),
                if (_selectedDate != null && !_noExpiry) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _selectedDate!.isBefore(today)
                            ? const Icon(Icons.error_rounded, size: 22, color: AppTheme.statusExpired)
                            : const Icon(Icons.event_available_rounded, size: 22, color: AppTheme.statusOk),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${DateFormat('dd/MM/yyyy').format(_selectedDate!)} • '
                            '${ExpiryText.relative(l10n, now, _selectedDate!)}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          Text(
            l10n.datePickerQuickTitle,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          DatePresetChips(today: today, onSelected: (d) => _choose(d)),
          const SizedBox(height: 18),

          Material(
            color: _noExpiry ? AppTheme.surfaceCardTinted : AppTheme.surfaceCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: _noExpiry ? AppTheme.carbonBlack : AppTheme.borderHairline,
                width: _noExpiry ? 2 : 1.5,
              ),
            ),
            child: CheckboxListTile(
              value: _noExpiry,
              activeColor: AppTheme.carbonBlack,
              minTileHeight: 64,
              title: Text(
                l10n.expiryNoDate,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.carbonBlack,
                ),
              ),
              controlAffinity: ListTileControlAffinity.leading,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              onChanged: (val) {
                FeedbackService.selection();
                setState(() {
                  _noExpiry = val ?? false;
                  if (_noExpiry) {
                    _isUnclear = false;
                    _fromCamera = false;
                  }
                });
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  final Color background;

  const _Banner({required this.text, required this.icon, required this.color, required this.background});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
