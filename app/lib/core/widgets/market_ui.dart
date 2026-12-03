import 'package:flutter/material.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';

/// Marketplace building blocks shared by every screen: the thick grey band
/// between sections, the bold shelf title with a "see all" link, and the red
/// checkout bar pinned to the bottom (count · action · total).

/// Full-width 8dp grey band that separates sections instead of card borders.
class SectionBand extends StatelessWidget {
  const SectionBand({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 8,
      width: double.infinity,
      child: ColoredBox(color: AppTheme.surfaceSunken),
    );
  }
}

/// Shelf title ("Use primeiro") with an optional red text link on the right.
class ShelfTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  const ShelfTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(16, 24, 8, 10),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                      height: 1.2,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.brandRed,
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                actionLabel!,
                style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
    );
  }
}

/// The red bar pinned under a list, like a delivery app's "Ver sacola":
/// a count bubble on the left, the action in the middle, the money on the right.
class CheckoutBar extends StatelessWidget {
  final String label;
  final int? count;
  final String? trailing;
  final VoidCallback? onPressed;
  final bool busy;

  /// What a screen reader announces, when the visible label leans on the
  /// count bubble ("Guardar na dispensa" + 6).
  final String? semanticLabel;

  const CheckoutBar({
    super.key,
    required this.label,
    this.semanticLabel,
    this.count,
    this.trailing,
    this.onPressed,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final bg = enabled || busy ? AppTheme.brandRed : AppTheme.surfaceCardTinted;
    final fg = enabled || busy ? Colors.white : AppTheme.textSecondary;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppTheme.surfaceCard,
        boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Semantics(
            button: true,
            enabled: enabled,
            label: [semanticLabel ?? label, ?trailing].join(', '),
            excludeSemantics: true,
            child: Material(
              color: bg,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: enabled ? onPressed : null,
                borderRadius: BorderRadius.circular(14),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 60),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        if (count != null)
                          Container(
                            constraints: const BoxConstraints(minWidth: 34),
                            height: 34,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: enabled || busy ? const Color(0xFFA8180F) : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$count',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: fg,
                              ),
                            ),
                          )
                        else
                          const SizedBox(width: 34),
                        const SizedBox(width: 10),
                        Expanded(
                          child: busy
                              ? const Center(
                                  child: SizedBox(
                                    width: 26,
                                    height: 26,
                                    child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                                  ),
                                )
                              // One line, shrunk a little if the phone uses
                              // large text, rather than an awkward 2-line break.
                              : FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    label,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: fg,
                                    ),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 34),
                          child: trailing == null
                              ? const SizedBox(width: 34)
                              : Text(
                                  trailing!,
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: fg,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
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
      ),
    );
  }
}

/// Small rounded tag (place, expiry) that can be tapped to change it.
class MetaTag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color foreground;
  final Color background;
  final VoidCallback? onTap;

  const MetaTag({
    super.key,
    required this.icon,
    required this.label,
    this.foreground = AppTheme.textPrimary,
    this.background = AppTheme.surfaceCardTinted,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(8, 5, 10, 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: foreground),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(8),
      child: onTap == null ? content : InkWell(onTap: onTap, borderRadius: BorderRadius.circular(8), child: content),
    );
  }
}

/// Location keys → icon and label, used across the pantry and import screens.
class StorageLocations {
  StorageLocations._();

  static const keys = ['pantry', 'fridge', 'freezer', 'lavabo'];

  static String label(AppLocalizations l10n, String location) {
    switch (location) {
      case 'fridge':
        return l10n.locationFridge;
      case 'freezer':
        return l10n.locationFreezer;
      case 'lavabo':
        return l10n.locationLavabo;
      case 'pantry':
      default:
        return l10n.locationPantry;
    }
  }

  static IconData icon(String location) {
    switch (location) {
      case 'fridge':
        return Icons.kitchen_outlined;
      case 'freezer':
        return Icons.ac_unit_rounded;
      case 'lavabo':
        return Icons.clean_hands_outlined;
      case 'pantry':
      default:
        return Icons.shelves;
    }
  }
}

/// Form field label: sentence case, bold, full contrast — never tiny caps.
class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: AppTheme.fontFamily,
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: AppTheme.textPrimary,
      ),
    );
  }
}

/// One block of a form: a bold title, an optional one-line explanation, then
/// the control. Every step of the add flow is built from these so titles,
/// helpers and gaps are the same size everywhere.
///
/// A trailing "(opcional)" in [title] is drawn in regular grey, so the name of
/// the field stays the loudest thing on the line.
class FormSection extends StatelessWidget {
  final String title;
  final String? helper;
  final Widget? trailing;
  final Widget child;

  const FormSection({super.key, required this.title, required this.child, this.helper, this.trailing});

  static const titleStyle = TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontSize: 19,
    fontWeight: FontWeight.w700,
    height: 1.25,
    color: AppTheme.textPrimary,
  );

  static const helperStyle = TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontSize: 15,
    height: 1.35,
    color: AppTheme.textSecondary,
  );

  @override
  Widget build(BuildContext context) {
    final optional = RegExp(r'^(.*?)\s*(\(opcional\))$').firstMatch(title);
    final heading = Semantics(
      header: true,
      child: optional == null
          ? Text(title, style: titleStyle)
          : Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${optional.group(1)} '),
                  TextSpan(
                    text: optional.group(2),
                    style: const TextStyle(fontWeight: FontWeight.w400, color: AppTheme.textSecondary),
                  ),
                ],
              ),
              style: titleStyle,
            ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: heading),
            ?trailing,
          ],
        ),
        if (helper != null) ...[const SizedBox(height: 4), Text(helper!, style: helperStyle)],
        const SizedBox(height: 12),
        child,
      ],
    );
  }
}

/// Gap between two [FormSection]s: wide enough that each block reads as its
/// own group, so no card borders are needed to separate them.
const formSectionGap = SizedBox(height: 32);

/// A choice the user picks from a set (place, size, unit). Grey when idle;
/// when chosen it turns soft red with a red outline and bold text, so the
/// state never depends on colour alone. Same look as the pantry's place tiles.
class SelectTile extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final bool expand;
  final double minHeight;

  /// Icon above a one-line label, for tiles in a grid (places): the name gets
  /// the full width, so "Despensa" never breaks mid-word with large text.
  final bool vertical;

  const SelectTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.expand = false,
    this.minHeight = 52,
    this.vertical = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppTheme.brandRed : AppTheme.textPrimary;
    final textStyle = TextStyle(
      fontFamily: AppTheme.fontFamily,
      fontSize: 16,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
      color: fg,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: selected ? AppTheme.brandRed : Colors.transparent, width: 2),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppTheme.brandRedSoft : AppTheme.surfaceCardTinted,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: vertical
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[Icon(icon, size: 26, color: fg), const SizedBox(height: 4)],
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(label, maxLines: 1, style: textStyle),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (icon != null) ...[Icon(icon, size: 22, color: fg), const SizedBox(width: 8)],
                        Flexible(
                          child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: textStyle),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
