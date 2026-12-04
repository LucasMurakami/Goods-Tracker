import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/big_date_picker.dart';
import 'package:dispensa_livre/core/widgets/expiry_display.dart';
import 'package:dispensa_livre/core/widgets/market_ui.dart';

/// Keyboard-free expiry editor (shortcuts and "sem validade" on top, then
/// month, day and year grids). [onSave] receives null for
/// "no expiry date".
Future<void> showExpiryPickerSheet(
  BuildContext context, {
  required DateTime? current,
  required DateTime now,
  required Future<void> Function(DateTime? date) onSave,
}) {
  final l10n = AppLocalizations.of(context);
  final today = DateTime(now.year, now.month, now.day);
  DateTime value = current ?? today;
  bool noExpiry = current == null;
  bool touched = current != null;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        final canSave = noExpiry || touched;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.expiryEditTitle,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FormSection(
                        title: l10n.datePickerQuickTitle,
                        child: ExpiryShortcuts(
                          today: today,
                          selectedDate: touched ? value : null,
                          noExpiry: noExpiry,
                          onDate: (d) => setSheet(() {
                            value = d;
                            touched = true;
                            noExpiry = false;
                          }),
                          onNoExpiry: (val) => setSheet(() => noExpiry = val),
                        ),
                      ),
                      const SizedBox(height: 28),
                      FormSection(
                        title: l10n.datePickerChoose,
                        child: BigDatePicker(
                          value: value,
                          today: today,
                          isPlaceholder: !touched || noExpiry,
                          firstYear: today.year - 1,
                          lastYear: today.year + 10,
                          onChanged: (d) => setSheet(() {
                            value = d;
                            touched = true;
                            noExpiry = false;
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Pinned: the chosen date and Salvar stay in view while the
              // grids scroll.
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppTheme.surfaceCard,
                  boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, -4))],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (noExpiry) ...[
                        ChosenDateBanner(text: l10n.expiryNoDate, expired: false),
                        const SizedBox(height: 10),
                      ] else if (touched) ...[
                        ChosenDateBanner(
                          text: '${DateFormat('dd/MM/yyyy').format(value)} • ${ExpiryText.relative(l10n, now, value)}',
                          expired: value.isBefore(today),
                        ),
                        const SizedBox(height: 10),
                      ],
                      FilledButton(
                        onPressed: canSave
                            ? () async {
                                await FeedbackService.success();
                                await onSave(noExpiry ? null : value);
                                if (ctx.mounted) Navigator.pop(ctx);
                              }
                            : null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(58),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Text(
                          l10n.saveDate,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
