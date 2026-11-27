import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';

/// Keyboard-free date entry (constitution II, spec AC3.4): three big columns,
/// day / month / year, each with large up and down buttons. Numbers are shown
/// the way they are printed on packages (27 / 12 / 2026), with the month name
/// under the month number as a reading aid.
///
/// When [isPlaceholder] is true the values are drawn in grey to show that no
/// date was chosen yet; any tap on an arrow picks a real date.
class BigDatePicker extends StatelessWidget {
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final bool isPlaceholder;
  final bool enabled;
  final int firstYear;
  final int lastYear;

  BigDatePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.isPlaceholder = false,
    this.enabled = true,
    int? firstYear,
    int? lastYear,
  })  : firstYear = firstYear ?? DateTime.now().year - 2,
        lastYear = lastYear ?? DateTime.now().year + 10;

  static int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  void _set({int? day, int? month, int? year}) {
    var y = year ?? value.year;
    var m = month ?? value.month;
    // Stepping past December/January carries into the next/previous year
    // (12/2026 ▲ → 01/2027), so the date never silently jumps to the past.
    if (m < 1) {
      m = 12;
      y -= 1;
    }
    if (m > 12) {
      m = 1;
      y += 1;
    }
    if (y < firstYear) y = firstYear;
    if (y > lastYear) y = lastYear;
    final maxDay = _daysInMonth(y, m);
    var d = day ?? value.day;
    if (day != null) {
      // Wrap around within the month when stepping the day itself.
      if (d < 1) d = maxDay;
      if (d > maxDay) d = 1;
    } else if (d > maxDay) {
      // Changing month/year: keep the day valid (31/01 → 28/02).
      d = maxDay;
    }
    FeedbackService.selection();
    onChanged(DateTime(y, m, d));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final monthName = DateFormat.MMM(locale).format(value).replaceAll('.', '');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: _Column(
            label: l10n.datePickerDay,
            value: value.day.toString().padLeft(2, '0'),
            muted: isPlaceholder,
            enabled: enabled,
            onUp: () => _set(day: value.day + 1),
            onDown: () => _set(day: value.day - 1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 3,
          child: _Column(
            label: l10n.datePickerMonth,
            value: value.month.toString().padLeft(2, '0'),
            caption: monthName,
            muted: isPlaceholder,
            enabled: enabled,
            onUp: () => _set(month: value.month + 1),
            onDown: () => _set(month: value.month - 1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 4,
          child: _Column(
            label: l10n.datePickerYear,
            value: '${value.year}',
            muted: isPlaceholder,
            enabled: enabled,
            onUp: () => _set(year: value.year + 1),
            onDown: () => _set(year: value.year - 1),
          ),
        ),
      ],
    );
  }
}

class _Column extends StatelessWidget {
  final String label;
  final String value;
  final String? caption;
  final bool muted;
  final bool enabled;
  final VoidCallback onUp;
  final VoidCallback onDown;

  const _Column({
    required this.label,
    required this.value,
    required this.muted,
    required this.enabled,
    required this.onUp,
    required this.onDown,
    this.caption,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = (!enabled || muted) ? AppTheme.textMuted : AppTheme.textPrimary;

    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        _ArrowButton(
          icon: Icons.keyboard_arrow_up_rounded,
          tooltip: l10n.datePickerIncrease(label),
          onPressed: enabled ? onUp : null,
        ),
        const SizedBox(height: 6),
        Semantics(
          label: '$label: $value',
          excludeSemantics: true,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCardTinted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                      color: color,
                    ),
                  ),
                ),
                // Every column keeps a caption line so the arrows line up.
                Text(
                    caption ?? ' ',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: muted ? AppTheme.textMuted : AppTheme.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        _ArrowButton(
          icon: Icons.keyboard_arrow_down_rounded,
          tooltip: l10n.datePickerDecrease(label),
          onPressed: enabled ? onDown : null,
        ),
      ],
    );
  }
}

class _ArrowButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _ArrowButton({required this.icon, required this.tooltip, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(56, 56),
          foregroundColor: AppTheme.textPrimary,
          side: const BorderSide(color: AppTheme.borderHairline, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Tooltip(
          message: tooltip,
          child: Icon(icon, size: 34),
        ),
      ),
    );
  }
}

/// Quick "+7 dias / +1 mês / …" shortcuts for fresh food without a printed
/// date. Each chip is at least 52dp tall.
class DatePresetChips extends StatelessWidget {
  final ValueChanged<DateTime> onSelected;
  final DateTime? today;

  const DatePresetChips({super.key, required this.onSelected, this.today});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final base = today ?? DateTime.now();
    final day = DateTime(base.year, base.month, base.day);
    DateTime addMonths(int m) {
      final target = DateTime(day.year, day.month + m, 1);
      final maxDay = DateTime(target.year, target.month + 1, 0).day;
      return DateTime(target.year, target.month, day.day > maxDay ? maxDay : day.day);
    }

    final presets = <(String, DateTime)>[
      (l10n.datePresetWeek, day.add(const Duration(days: 7))),
      (l10n.datePresetTwoWeeks, day.add(const Duration(days: 15))),
      (l10n.datePresetMonth, addMonths(1)),
      (l10n.datePresetThreeMonths, addMonths(3)),
      (l10n.datePresetSixMonths, addMonths(6)),
      (l10n.datePresetYear, addMonths(12)),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (label, date) in presets)
          Material(
            color: AppTheme.surfaceCardTinted,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                FeedbackService.selection();
                onSelected(date);
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52, minWidth: 64),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
