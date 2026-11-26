import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/core/widgets/app_back_button.dart';
import 'package:dispensa_livre/core/widgets/big_button.dart';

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
  final Widget? bottomWidget;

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
    this.bottomWidget,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
            style: theme.textTheme.titleLarge,
          ),
          centerTitle: false,
          actions: [
            if (showCloseButton)
              IconButton(
                icon: const Icon(Icons.close, size: 28),
                tooltip: 'Cancelar',
                onPressed: onClose ?? () {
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
            if (subtitle != null)
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        subtitle!,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.textTheme.bodyMedium?.color,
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
            if (bottomWidget != null || onPrimaryAction != null)
              Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  border: Border(
                    top: BorderSide(
                      color: theme.dividerColor,
                      width: 1.5,
                    ),
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: bottomWidget ??
                        BigButton(
                          label: primaryActionLabel ?? 'Continuar',
                          onPressed: onPrimaryAction,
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
