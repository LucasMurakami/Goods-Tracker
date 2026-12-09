import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';

/// Keyboard-free date entry (constitution II, spec AC3.4) by tapping what is
/// printed on the package: the month, the day, and only if needed the year.
/// Usually two taps, instead of stepping arrows one day at a time.
///
/// Month comes first so the day grid only offers days that exist (no 31/02).
/// Picking a month that has already passed this year assumes next year, the
/// common case for expiry dates; the year row is there to correct it.
///
/// When [isPlaceholder] is true nothing is marked yet; the first tap picks a
/// real date.
class BigDatePicker extends StatelessWidget {
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final bool isPlaceholder;
  final bool enabled;
  final int firstYear;
  final int lastYear;
  final DateTime today;

  BigDatePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.isPlaceholder = false,
    this.enabled = true,
    int? firstYear,
    int? lastYear,
    DateTime? today,
  }) : today = today ?? DateTime.now(),
       firstYear = firstYear ?? DateTime.now().year - 2,
       lastYear = lastYear ?? DateTime.now().year + 25;

  static int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  DateTime _build(int year, int month, int day) {
    final y = year.clamp(firstYear, lastYear);
    final max = daysInMonth(y, month);
    return DateTime(y, month, day > max ? max : day);
  }

  void _pickMonth(int month) {
    var year = value.year;
    // March picked in December: that's next March.
    final startOfToday = DateTime(today.year, today.month);
    if (DateTime(year, month).isBefore(startOfToday) && year == today.year && year + 1 <= lastYear) {
      year += 1;
    }
    FeedbackService.selection();
    onChanged(_build(year, month, value.day));
  }

  void _pickDay(int day) {
    FeedbackService.selection();
    onChanged(_build(value.year, value.month, day));
  }

  void _pickYear(int year) {
    FeedbackService.selection();
    onChanged(_build(year, value.month, value.day));
  }

  int get _baseMaxYear => today.year + 4 > lastYear ? lastYear : today.year + 4;

  bool get _hasMoreYears => lastYear > _baseMaxYear;

  List<int> get _years {
    final from = today.year < firstYear ? firstYear : today.year;
    final to = _baseMaxYear;
    final years = [for (var y = from; y <= to; y++) y];
    if (!years.contains(value.year) && value.year >= firstYear && value.year <= lastYear) {
      years.add(value.year);
      years.sort();
    }
    return years;
  }

  Future<void> _showMoreYearsSheet(BuildContext context) async {
    final startYear = _baseMaxYear + 1;
    final extraYears = [for (var y = startYear; y <= lastYear; y++) y];
    if (extraYears.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Escolher ano',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Anos a partir de $startYear',
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 15,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                  ),
                  child: GridView.builder(
                    shrinkWrap: true,
                    itemCount: extraYears.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      mainAxisExtent: 56,
                    ),
                    itemBuilder: (_, index) {
                      final y = extraYears[index];
                      return _Cell(
                        label: '$y',
                        semanticLabel: '$y',
                        selected: !isPlaceholder && value.year == y,
                        enabled: true,
                        onTap: () {
                          _pickYear(y);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final chosen = !isPlaceholder;
    final days = daysInMonth(value.year, value.month);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PartLabel(l10n.datePickerMonth),
        _Grid(
          columns: 4,
          children: [
            for (var m = 1; m <= 12; m++)
              _Cell(
                label: m.toString().padLeft(2, '0'),
                caption: DateFormat.MMM(locale).format(DateTime(2000, m)).replaceAll('.', ''),
                semanticLabel: '${l10n.datePickerMonth} ${DateFormat.MMMM(locale).format(DateTime(2000, m))}',
                selected: chosen && value.month == m,
                enabled: enabled,
                onTap: () => _pickMonth(m),
              ),
          ],
        ),
        const SizedBox(height: 20),
        _PartLabel(l10n.datePickerDay),
        _Grid(
          columns: 6,
          children: [
            for (var d = 1; d <= days; d++)
              _Cell(
                label: '$d',
                semanticLabel: '${l10n.datePickerDay} $d',
                selected: chosen && value.day == d,
                enabled: enabled,
                onTap: () => _pickDay(d),
              ),
          ],
        ),
        const SizedBox(height: 20),
        _PartLabel(l10n.datePickerYear),
        _Grid(
          columns: 3,
          children: [
            for (final y in _years)
              _Cell(
                label: '$y',
                semanticLabel: '${l10n.datePickerYear} $y',
                selected: chosen && value.year == y,
                enabled: enabled,
                onTap: () => _pickYear(y),
              ),
            if (_hasMoreYears)
              _Cell(
                label: '+',
                icon: Icons.add_rounded,
                semanticLabel: 'Escolher outro ano',
                selected: false,
                enabled: enabled,
                onTap: () => _showMoreYearsSheet(context),
              ),
          ],
        ),
      ],
    );
  }
}

class _PartLabel extends StatelessWidget {
  final String text;
  const _PartLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 16, color: AppTheme.textSecondary),
      ),
    );
  }
}

/// Equal-width cells, [columns] per row, 8dp apart.
class _Grid extends StatelessWidget {
  final int columns;
  final List<Widget> children;

  const _Grid({required this.columns, required this.children});

  @override
  Widget build(BuildContext context) {
    // Rows of Expanded cells (not a LayoutBuilder), so the grid also works
    // inside sheets and scroll views that measure their content first.
    const gap = 8.0;
    final rows = <Widget>[];
    for (var start = 0; start < children.length; start += columns) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: gap));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = start; i < start + columns; i++) ...[
                if (i > start) const SizedBox(width: gap),
                Expanded(child: i < children.length ? children[i] : const SizedBox()),
              ],
            ],
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }
}

/// One tappable number. The chosen one is solid red with white bold text, so
/// the picked date reads at a glance across the three grids.
class _Cell extends StatelessWidget {
  final String label;
  final String? caption;
  final String semanticLabel;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  /// Shown instead of [label] above the caption.
  final IconData? icon;

  const _Cell({
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.caption,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final fg = !enabled
        ? AppTheme.textMuted
        : selected
        ? Colors.white
        : AppTheme.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: selected && enabled ? AppTheme.brandRed : AppTheme.surfaceCardTinted,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: caption == null ? 52 : 64),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null)
                        Icon(icon, size: 26, color: fg)
                      else
                        Text(
                          label,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 20,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                            color: fg,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      if (caption != null)
                        Text(
                          caption!,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 14,
                            color: selected && enabled ? Colors.white : AppTheme.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The picked date in words ("10/01/2027 • Vence em 20 dias"), tinted by
/// status so a date already past stands out.
class ChosenDateBanner extends StatelessWidget {
  final String text;
  final bool expired;

  const ChosenDateBanner({super.key, required this.text, required this.expired});

  @override
  Widget build(BuildContext context) {
    final color = expired ? AppTheme.statusExpired : AppTheme.statusOk;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: expired ? AppTheme.statusExpiredBg : AppTheme.statusOkBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(expired ? Icons.error_rounded : Icons.event_available_rounded, size: 24, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The one-tap answers, shown above the date grids so they are seen without
/// scrolling: "+7 dias … +6 meses" for fresh food with no printed date, and
/// "Sem validade". The one matching the current answer is marked; tapping
/// "Sem validade" again clears it.
class ExpiryShortcuts extends StatelessWidget {
  final DateTime today;

  /// The date currently chosen, or null when none is (or "sem validade" is).
  final DateTime? selectedDate;
  final bool noExpiry;
  final ValueChanged<DateTime> onDate;
  final ValueChanged<bool> onNoExpiry;

  const ExpiryShortcuts({
    super.key,
    required this.today,
    required this.selectedDate,
    required this.noExpiry,
    required this.onDate,
    required this.onNoExpiry,
  });

  static List<DateTime> presetDates(DateTime today) {
    final day = DateTime(today.year, today.month, today.day);
    DateTime addMonths(int m) {
      final target = DateTime(day.year, day.month + m, 1);
      final maxDay = BigDatePicker.daysInMonth(target.year, target.month);
      return DateTime(target.year, target.month, day.day > maxDay ? maxDay : day.day);
    }

    return [
      day.add(const Duration(days: 7)),
      day.add(const Duration(days: 15)),
      addMonths(1),
      addMonths(3),
      addMonths(6),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dates = presetDates(today);
    final labels = [
      l10n.datePresetWeek,
      l10n.datePresetTwoWeeks,
      l10n.datePresetMonth,
      l10n.datePresetThreeMonths,
      l10n.datePresetSixMonths,
    ];
    final picked = selectedDate == null || noExpiry
        ? null
        : DateTime(selectedDate!.year, selectedDate!.month, selectedDate!.day);

    return _Grid(
      columns: 3,
      children: [
        for (var i = 0; i < dates.length; i++)
          _Cell(
            label: labels[i].split(' ').first,
            caption: labels[i].split(' ').skip(1).join(' '),
            semanticLabel: labels[i],
            selected: picked == dates[i],
            enabled: true,
            onTap: () {
              FeedbackService.selection();
              onDate(dates[i]);
            },
          ),
        _Cell(
          label: l10n.datePresetNoExpiry,
          icon: Icons.event_busy_rounded,
          caption: l10n.datePresetNoExpiry,
          semanticLabel: l10n.expiryNoDate,
          selected: noExpiry,
          enabled: true,
          onTap: () {
            FeedbackService.selection();
            onNoExpiry(!noExpiry);
          },
        ),
      ],
    );
  }
}
