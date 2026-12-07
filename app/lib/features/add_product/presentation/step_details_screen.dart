import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/core/widgets/market_ui.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/big_button.dart';
import 'package:dispensa_livre/core/widgets/step_scaffold.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';
import 'package:dispensa_livre/features/family/data/family_sync_service.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';

enum PackagingUnit {
  none, // Nenhum
  ml, // ML
  l, // Litro
  g, // Gramas
  kg, // Quilogramas
  other, // Outros (inserir valor)
}

class _UnitDefinition {
  final PackagingUnit unit;
  final IconData icon;
  final List<String> presets;

  const _UnitDefinition({required this.unit, required this.icon, this.presets = const []});

  String label(AppLocalizations l10n) => switch (unit) {
    PackagingUnit.none => l10n.unitNone,
    PackagingUnit.ml => l10n.unitMl,
    PackagingUnit.l => l10n.unitLiter,
    PackagingUnit.g => l10n.unitGrams,
    PackagingUnit.kg => l10n.unitKilograms,
    PackagingUnit.other => l10n.unitOther,
  };
}

const List<_UnitDefinition> _units = [
  _UnitDefinition(unit: PackagingUnit.none, icon: Icons.remove_circle_outline, presets: []),
  _UnitDefinition(
    unit: PackagingUnit.ml,
    icon: Icons.local_drink_outlined,
    presets: ['150 ml', '200 ml', '250 ml', '350 ml', '500 ml', '600 ml', '750 ml', '900 ml'],
  ),
  _UnitDefinition(
    unit: PackagingUnit.l,
    icon: Icons.water_drop_outlined,
    presets: ['1 L', '1,5 L', '2 L', '3 L', '5 L'],
  ),
  _UnitDefinition(
    unit: PackagingUnit.g,
    icon: Icons.scale_outlined,
    presets: ['50 g', '100 g', '150 g', '200 g', '250 g', '400 g', '500 g', '800 g'],
  ),
  _UnitDefinition(
    unit: PackagingUnit.kg,
    icon: Icons.fitness_center_outlined,
    presets: ['1 kg', '2 kg', '5 kg', '10 kg'],
  ),
  _UnitDefinition(unit: PackagingUnit.other, icon: Icons.edit_note_rounded, presets: []),
];

class StepDetailsScreen extends ConsumerStatefulWidget {
  const StepDetailsScreen({super.key});

  @override
  ConsumerState<StepDetailsScreen> createState() => _StepDetailsScreenState();
}

class _StepDetailsScreenState extends ConsumerState<StepDetailsScreen> {
  int _quantity = 1;
  late TextEditingController _priceController;
  late TextEditingController _quantityLabelController;
  String _location = 'pantry';
  bool _saving = false;

  PackagingUnit _selectedUnit = PackagingUnit.none;
  String? _selectedPreset;

  String? _targetPantryId;

  @override
  void initState() {
    super.initState();
    _targetPantryId = ref.read(activePantryProvider);
    final draft = ref.read(addProductControllerProvider);
    _quantity = draft.quantity;
    _location = draft.location;
    _quantityLabelController = TextEditingController(text: draft.quantityLabel ?? '');
    _priceController = TextEditingController(
      text: draft.priceCents != null ? (draft.priceCents! / 100).toStringAsFixed(2) : '',
    );

    _initUnitFromDraft(draft.quantityLabel);
  }

  void _initUnitFromDraft(String? label) {
    if (label == null || label.trim().isEmpty) {
      _selectedUnit = PackagingUnit.none;
      _selectedPreset = null;
      return;
    }

    final trimmed = label.trim();
    for (final def in _units) {
      if (def.presets.contains(trimmed)) {
        _selectedUnit = def.unit;
        _selectedPreset = trimmed;
        return;
      }
    }

    final lower = trimmed.toLowerCase();
    if (lower.endsWith('ml')) {
      _selectedUnit = PackagingUnit.ml;
      _selectedPreset = trimmed;
      return;
    } else if (lower.endsWith('kg') || lower.contains('quilo')) {
      _selectedUnit = PackagingUnit.kg;
      _selectedPreset = trimmed;
      return;
    } else if (lower.endsWith('g') || lower.contains('grama')) {
      _selectedUnit = PackagingUnit.g;
      _selectedPreset = trimmed;
      return;
    } else if (lower.endsWith('l') || lower.contains('litro')) {
      _selectedUnit = PackagingUnit.l;
      _selectedPreset = trimmed;
      return;
    }

    _selectedUnit = PackagingUnit.other;
    _selectedPreset = null;
  }

  void _onUnitSelected(PackagingUnit unit) {
    setState(() {
      _selectedUnit = unit;
      if (unit == PackagingUnit.none) {
        _selectedPreset = null;
        _quantityLabelController.clear();
      } else if (unit == PackagingUnit.other) {
        _selectedPreset = null;
      } else {
        final def = _units.firstWhere((u) => u.unit == unit);
        if (_selectedPreset == null || !def.presets.contains(_selectedPreset)) {
          _selectedPreset = null;
          _quantityLabelController.clear();
        } else {
          _quantityLabelController.text = _selectedPreset!;
        }
      }
    });
  }

  void _onPresetSelected(String preset) {
    setState(() {
      if (_selectedPreset == preset) {
        _selectedPreset = null;
        _quantityLabelController.clear();
      } else {
        _selectedPreset = preset;
        _quantityLabelController.text = preset;
      }
    });
  }

  @override
  void dispose() {
    _priceController.dispose();
    _quantityLabelController.dispose();
    super.dispose();
  }

  Future<void> _saveCurrentDraft({required bool addAnotherDate}) async {
    // A second tap while saving (shaky hands) must not store the item twice.
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _doSave(addAnotherDate: addAnotherDate);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _doSave({required bool addAnotherDate}) async {
    final rawPrice = double.tryParse(_priceController.text.replaceAll(',', '.'));
    final priceCents = rawPrice != null ? (rawPrice * 100).round() : null;

    final String? qLabel;
    if (_selectedUnit == PackagingUnit.none) {
      qLabel = null;
    } else if (_selectedUnit == PackagingUnit.other) {
      final text = _quantityLabelController.text.trim();
      qLabel = text.isNotEmpty ? text : null;
    } else {
      qLabel = _selectedPreset;
    }

    ref.read(addProductControllerProvider.notifier).setQuantity(_quantity);
    ref.read(addProductControllerProvider.notifier).setPriceCents(priceCents);
    ref.read(addProductControllerProvider.notifier).setLocation(_location);
    ref.read(addProductControllerProvider.notifier).setQuantityLabel(qLabel);

    final draft = ref.read(addProductControllerProvider);
    final repo = ref.read(pantryRepositoryProvider);
    final String pantryId = (_targetPantryId ?? ref.read(activePantryProvider)) as String;

    await repo.addProductAndItem(
      pantryId: pantryId,
      name: draft.name,
      barcode: draft.barcode,
      brand: draft.brand,
      quantityLabel: draft.quantityLabel,
      imageUrl: draft.imageUrl,
      photoPath: draft.photoPath,
      categoryKey: draft.categoryKey,
      quantity: draft.quantity,
      priceCents: draft.priceCents,
      expirationDate: draft.expirationDate,
      location: draft.location,
    );
    if (pantryId != 'personal') {
      ref.read(familySyncServiceProvider).scheduleDebouncedSync();
    }

    await FeedbackService.success();

    if (!mounted) return;

    if (addAnotherDate) {
      ref.read(addProductControllerProvider.notifier).resetForNewBatch();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.carbonBlack,
          content: Text(
            'Lote salvo! Selecione a próxima data para "${draft.name}".',
            style: const TextStyle(fontFamily: AppTheme.fontFamily, fontWeight: FontWeight.w700),
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 3),
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.pushReplacement('/add/expiry');
      }
    } else {
      context.go('/add/done');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final families = ref.watch(familyPantriesStreamProvider).asData?.value ?? const [];
    final selectedPantryId = _targetPantryId ?? ref.read(activePantryProvider);

    return StepScaffold(
      title: l10n.stepDetailsTitle,
      subtitle: l10n.stepDetailsSubtitle,
      step: 3,
      fallbackRoute: '/add/expiry',
      onClose: () {
        ref.read(addProductControllerProvider.notifier).reset();
        context.go('/pantry');
      },
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/add/expiry');
        }
      },
      bottomWidget: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BigButton(
            label: l10n.btnSave,
            icon: Icons.check_rounded,
            onPressed: _saving ? null : () => _saveCurrentDraft(addAnotherDate: false),
          ),
          const SizedBox(height: 8),
          BigButton(
            label: 'Salvar e adicionar outra data',
            icon: Icons.playlist_add_rounded,
            tonal: true,
            onPressed: _saving ? null : () => _saveCurrentDraft(addAnotherDate: true),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (families.isNotEmpty) ...[
            FormSection(
              title: 'Guardar em',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SelectTile(
                    label: l10n.navPantry,
                    icon: Icons.person_outline,
                    minHeight: 48,
                    selected: selectedPantryId == 'personal',
                    onTap: () => setState(() => _targetPantryId = 'personal'),
                  ),
                  for (final f in families)
                    SelectTile(
                      label: f.name,
                      icon: Icons.family_restroom,
                      minHeight: 48,
                      selected: selectedPantryId == f.id,
                      onTap: () => setState(() => _targetPantryId = f.id),
                    ),
                ],
              ),
            ),
            formSectionGap,
          ],
          FormSection(
            title: l10n.quantityLabel,
            helper: 'Quantas unidades você comprou',
            child: _QuantityStepper(value: _quantity, onChanged: (q) => setState(() => _quantity = q)),
          ),
          formSectionGap,
          FormSection(
            title: l10n.locationLabel,
            child: Column(
              children: [
                Row(
                  children: [
                    _locationTile('pantry', l10n.locationPantry, Icons.shelves),
                    const SizedBox(width: 10),
                    _locationTile('fridge', l10n.locationFridge, Icons.kitchen_outlined),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _locationTile('freezer', l10n.locationFreezer, Icons.ac_unit_rounded),
                    const SizedBox(width: 10),
                    _locationTile('lavabo', l10n.locationLavabo, Icons.clean_hands_outlined),
                  ],
                ),
              ],
            ),
          ),
          formSectionGap,
          FormSection(
            title: 'Unidade de medida',
            helper: 'O tamanho da embalagem, se quiser anotar',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final unitDef in _units)
                      SelectTile(
                        label: unitDef.label(l10n),
                        icon: unitDef.icon,
                        minHeight: 48,
                        selected: _selectedUnit == unitDef.unit,
                        onTap: () => _onUnitSelected(unitDef.unit),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildUnitContent(),
              ],
            ),
          ),
          formSectionGap,
          FormSection(
            title: l10n.priceLabel,
            child: TextField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
              decoration: const InputDecoration(
                // Always visible (prefixText hides until focus), so the field
                // says "money" before anyone taps it.
                prefixIcon: Padding(
                  padding: EdgeInsets.only(left: 16, right: 6),
                  child: Text(
                    'R\$',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                prefixIconConstraints: BoxConstraints(minWidth: 0, minHeight: 0),
                hintText: '0,00',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnitContent() {
    final l10n = AppLocalizations.of(context);
    if (_selectedUnit == PackagingUnit.none) {
      return const Text(
        'Nenhum tamanho definido (o item será contado apenas por unidades).',
        style: FormSection.helperStyle,
      );
    }

    if (_selectedUnit == PackagingUnit.other) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Digite o tamanho ou medida da embalagem:',
            style: TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 16, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _quantityLabelController,
            style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 18, color: AppTheme.textPrimary),
            decoration: InputDecoration(
              hintText: l10n.quantityLabelHint,
              suffixIcon: _quantityLabelController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 22),
                      tooltip: l10n.btnCancel,
                      onPressed: () {
                        setState(() {
                          _quantityLabelController.clear();
                        });
                      },
                    )
                  : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      );
    }

    final def = _units.firstWhere((u) => u.unit == _selectedUnit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.unitCommonSizes(def.label(l10n)),
          style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 16, color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in def.presets)
              SelectTile(
                label: preset,
                minHeight: 48,
                selected: _selectedPreset == preset,
                onTap: () => _onPresetSelected(preset),
              ),
          ],
        ),
      ],
    );
  }

  Widget _locationTile(String key, String label, IconData icon) {
    return Expanded(
      child: SelectTile(
        label: label,
        icon: icon,
        expand: true,
        vertical: true,
        minHeight: 72,
        selected: _location == key,
        onTap: () => setState(() => _location = key),
      ),
    );
  }
}

/// Big − 3 + control: 56dp buttons and a number large enough to check at a
/// glance. Minus is disabled (not hidden) at 1.
class _QuantityStepper extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const _QuantityStepper({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, String tooltip, VoidCallback? onTap) => SizedBox(
      width: 64,
      height: 56,
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        style: IconButton.styleFrom(
          backgroundColor: AppTheme.surfaceCardTinted,
          disabledBackgroundColor: AppTheme.surfaceSunken,
          foregroundColor: AppTheme.textPrimary,
          disabledForegroundColor: AppTheme.textMuted,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        icon: Icon(icon, size: 28),
      ),
    );

    return Row(
      children: [
        button(Icons.remove_rounded, 'Diminuir', value > 1 ? () => onChanged(value - 1) : null),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        button(Icons.add_rounded, 'Aumentar', () => onChanged(value + 1)),
      ],
    );
  }
}
