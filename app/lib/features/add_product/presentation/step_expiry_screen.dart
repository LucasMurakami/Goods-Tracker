import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/core/widgets/big_date_picker.dart';
import 'package:dispensa_livre/core/widgets/expiry_display.dart';
import 'package:dispensa_livre/core/widgets/market_ui.dart';
import 'package:dispensa_livre/core/widgets/step_scaffold.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';

/// Step 2 of the add flow: "Quando vence?" (spec US3).
///
/// Keyboard-free: tap the month and day printed on the package (the year is
/// inferred), or a shortcut above the grids (AC3.4) such as "Sem validade". The Continuar button is always visible; until a
/// date is chosen it is disabled with a one-line hint.
class StepExpiryScreen extends ConsumerStatefulWidget {
  const StepExpiryScreen({super.key});

  @override
  ConsumerState<StepExpiryScreen> createState() => _StepExpiryScreenState();
}

class _StepExpiryScreenState extends ConsumerState<StepExpiryScreen> {
  DateTime? _selectedDate;
  bool _noExpiry = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = ref.read(addProductControllerProvider).expirationDate;
  }

  void _choose(DateTime date) {
    setState(() {
      _selectedDate = DateTime(date.year, date.month, date.day);
      _noExpiry = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider).now();
    final today = DateTime(now.year, now.month, now.day);

    // Reset date selection if batch was reset (e.g. from "Salvar e adicionar outra data")
    ref.listen(addProductControllerProvider.select((d) => d.expirationDate), (prev, next) {
      if (next == null && _selectedDate != null) {
        setState(() {
          _selectedDate = null;
          _noExpiry = false;
        });
      }
    });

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
              ref.read(addProductControllerProvider.notifier).setExpirationDate(_noExpiry ? null : _selectedDate);
              context.push('/add/details');
            }
          : null,
      primaryActionLabel: l10n.btnContinue,
      primaryActionHint: l10n.stepExpiryHint,
      primaryActionStatus: _noExpiry
          ? ChosenDateBanner(text: l10n.expiryNoDate, expired: false)
          : _selectedDate != null
          ? ChosenDateBanner(
              text:
                  '${DateFormat('dd/MM/yyyy').format(_selectedDate!)} • '
                  '${ExpiryText.relative(l10n, now, _selectedDate!)}',
              expired: _selectedDate!.isBefore(today),
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormSection(
            title: l10n.datePickerQuickTitle,
            helper: l10n.datePickerQuickHelper,
            child: ExpiryShortcuts(
              today: today,
              selectedDate: _selectedDate,
              noExpiry: _noExpiry,
              onDate: _choose,
              onNoExpiry: (val) => setState(() => _noExpiry = val),
            ),
          ),
          formSectionGap,
          FormSection(
            title: l10n.datePickerChoose,
            child: BigDatePicker(
              value: _selectedDate ?? today,
              isPlaceholder: _selectedDate == null || _noExpiry,
              firstYear: today.year - 1,
              lastYear: today.year + 10,
              today: today,
              onChanged: _choose,
            ),
          ),
        ],
      ),
    );
  }
}
