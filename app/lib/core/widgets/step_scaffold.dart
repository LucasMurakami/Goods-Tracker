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
    this.bottomWidget,
    this.step,
    this.totalSteps = 3,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
          leading: AppBackButton(
            onPressed: onBack,
            fallbackRoute: fallbackRoute,
          ),
          title: Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          centerTitle: false,
          actions: [
            if (showCloseButton)
              IconButton(
                icon: const Icon(Icons.close, size: 28),
                tooltip: l10n.btnCancel,
                style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
                onPressed: onClose ??
                    () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/pantry');
                      }
                    },
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (step != null) _StepProgress(step: step!, total: totalSteps),
              if (subtitle != null)
                Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          subtitle!,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 17,
                            height: 1.35,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: body,
                    ),
                  ),
                ),
              ),
              if (showPrimary)
                Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    border: Border(
                      top: BorderSide(color: theme.dividerColor, width: 1.5),
                    ),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: bottomWidget ??
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (onPrimaryAction == null && primaryActionHint != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.info_outline_rounded,
                                          size: 20, color: AppTheme.textSecondary),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          primaryActionHint!,
                                          style: const TextStyle(
                                            fontFamily: AppTheme.fontFamily,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              BigButton(
                                label: primaryActionLabel ?? l10n.btnContinue,
                                onPressed: onPrimaryAction,
                              ),
                            ],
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

class _StepProgress extends StatelessWidget {
  final int step;
  final int total;

  const _StepProgress({required this.step, required this.total});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
        child: Semantics(
          label: l10n.stepProgress(step, total),
          excludeSemantics: true,
          child: Row(
            children: [
              Text(
                l10n.stepProgress(step, total),
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.brandRed,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
