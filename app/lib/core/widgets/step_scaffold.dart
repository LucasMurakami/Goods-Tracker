import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/app_back_button.dart';
import 'package:dispensa_livre/core/widgets/big_button.dart';

/// Layout for one step of a linear flow (constitution III): a clear
/// "Voltar", a "Passo N de M" progress bar, and one big primary button that is
/// always visible. When the step is not complete yet, the button is shown
/// disabled together with [primaryActionHint] explaining what is missing,
/// instead of disappearing.
class StepScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget body;
  final VoidCallback? onBack;
  final String? fallbackRoute;
  final VoidCallback? onClose;
  final bool showCloseButton;
  final VoidCallback? onPrimaryAction;
  final String? primaryActionLabel;
  final String? primaryActionHint;

  /// Shown above the enabled primary button: a short confirmation of what
  /// the user chose, kept in view however far the body scrolls.
  final Widget? primaryActionStatus;
  final Widget? bottomWidget;
  final int? step;
  final int totalSteps;

  const StepScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.body,
    this.onBack,
    this.fallbackRoute,
    this.onClose,
    this.showCloseButton = true,
    this.onPrimaryAction,
    this.primaryActionLabel,
    this.primaryActionHint,
    this.primaryActionStatus,
    this.bottomWidget,
    this.step,
    this.totalSteps = 3,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final showPrimary = bottomWidget != null || onPrimaryAction != null || primaryActionLabel != null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (onBack != null) {
          onBack!();
        } else {
          AppBackButton.goBack(context, fallbackRoute: fallbackRoute);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 64,
          leading: AppBackButton(onPressed: onBack, fallbackRoute: fallbackRoute),
          // The bar only says where you are; the question itself is the
          // page heading below, big enough to read at arm's length.
          title: step != null ? _StepProgress(step: step!, total: totalSteps) : null,
          titleSpacing: 4,
          centerTitle: false,
          actions: [
            if (showCloseButton)
              IconButton(
                icon: const Icon(Icons.close, size: 28),
                tooltip: l10n.btnCancel,
                style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
                onPressed:
                    onClose ??
                    () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/pantry');
                      }
                    },
              ),
            const SizedBox(width: 4),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _StepHeading(title: title, subtitle: subtitle),
                          const SizedBox(height: 28),
                          body,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (showPrimary)
                DecoratedBox(
                  decoration: const BoxDecoration(
                    color: AppTheme.surfaceCard,
                    boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, -4))],
                  ),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child:
                            bottomWidget ??
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (onPrimaryAction == null && primaryActionHint != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Text(
                                      primaryActionHint!,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 15,
                                        height: 1.3,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                if (onPrimaryAction != null && primaryActionStatus != null) ...[
                                  primaryActionStatus!,
                                  const SizedBox(height: 10),
                                ],
                                BigButton(label: primaryActionLabel ?? l10n.btnContinue, onPressed: onPrimaryAction),
                              ],
                            ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The step's question ("Quando vence?") and one line on how to answer it.
class _StepHeading extends StatelessWidget {
  final String title;
  final String? subtitle;

  const _StepHeading({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              height: 1.15,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 17,
              height: 1.4,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _StepProgress extends StatelessWidget {
  final int step;
  final int total;

  const _StepProgress({required this.step, required this.total});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: l10n.stepProgress(step, total),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.stepProgress(step, total),
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 1; i <= total; i++) ...[
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: i <= step ? AppTheme.brandRed : AppTheme.surfaceCardTinted,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                if (i < total) const SizedBox(width: 6),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
