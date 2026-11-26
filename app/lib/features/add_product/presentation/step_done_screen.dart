import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/big_button.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';

class StepDoneScreen extends ConsumerWidget {
  const StepDoneScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final draft = ref.watch(addProductControllerProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        ref.read(addProductControllerProvider.notifier).reset();
        context.go('/pantry');
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: Colors.green.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle,
                    color: Color(0xFF1B7F3B),
                    size: 64,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Pronto!',
                  style: theme.textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.savedSuccess(draft.name.isNotEmpty ? draft.name : 'O produto'),
                  style: theme.textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const Spacer(),
                BigButton(
                  label: 'Outro lote deste produto',
                  icon: Icons.event_repeat_rounded,
                  isPrimary: true,
                  onPressed: () {
                    ref.read(addProductControllerProvider.notifier).resetForNewBatch();
                    context.push('/add/expiry');
                  },
                ),
              const SizedBox(height: 12),
              BigButton(
                label: l10n.btnAddAnother,
                icon: Icons.add_circle_outline,
                isPrimary: false,
                onPressed: () {
                  ref.read(addProductControllerProvider.notifier).reset();
                  context.go('/add');
                },
              ),
              const SizedBox(height: 12),
              BigButton(
                label: l10n.btnViewPantry,
                icon: Icons.inventory_2_outlined,
                isPrimary: false,
                onPressed: () {
                  ref.read(addProductControllerProvider.notifier).reset();
                  context.go('/pantry');
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
}
