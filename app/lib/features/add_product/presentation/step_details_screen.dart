import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/big_button.dart';
import 'package:dispensa_livre/core/widgets/step_scaffold.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';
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

  const _UnitDefinition({
    required this.unit,
    required this.icon,
    this.presets = const [],
  });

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
  _UnitDefinition(
    unit: PackagingUnit.none,
    icon: Icons.remove_circle_outline,
    presets: [],
  ),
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
  _UnitDefinition(
    unit: PackagingUnit.other,
    icon: Icons.edit_note_rounded,
    presets: [],
  ),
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

  @override
  void initState() {
    super.initState();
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

    await repo.addProductAndItem(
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

    await FeedbackService.success();

    if (!mounted) return;

    if (addAnotherDate) {
      ref.read(addProductControllerProvider.notifier).resetForNewBatch();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.carbonBlack,
          content: Text(
            'Lote salvo! Selecione a próxima data para "${draft.name}".',
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontWeight: FontWeight.w700,
            ),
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
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              side: const BorderSide(color: AppTheme.carbonBlack, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              foregroundColor: AppTheme.carbonBlack,
            ),
            icon: const Icon(Icons.playlist_add_rounded, size: 22),
            label: const Text(
              'Salvar e adicionar outra data',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            onPressed: _saving ? null : () => _saveCurrentDraft(addAnotherDate: true),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Quantity Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.borderHairline, width: 1.0),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.quantityLabel.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: AppTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Total de unidades',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: _quantity > 1 ? () => setState(() => _quantity--) : null,
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _quantity > 1 ? AppTheme.surfaceBackground : const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                        ),
                        child: Icon(
                          Icons.remove,
                          size: 20,
                          color: _quantity > 1 ? AppTheme.carbonBlack : AppTheme.textMuted,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '$_quantity',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.carbonBlack,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => setState(() => _quantity++),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceBackground,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                        ),
                        child: const Icon(
                          Icons.add,
                          size: 20,
                          color: AppTheme.carbonBlack,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. Storage Location Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.borderHairline, width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.locationLabel.toUpperCase(),
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: AppTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _locationTile('pantry', l10n.locationPantry, Icons.shelves),
                    const SizedBox(width: 8),
                    _locationTile('fridge', l10n.locationFridge, Icons.kitchen),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _locationTile('freezer', l10n.locationFreezer, Icons.ac_unit),
                    const SizedBox(width: 8),
                    _locationTile('lavabo', l10n.locationLavabo, Icons.clean_hands_outlined),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3. Packaging & Measure Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.borderHairline, width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Unidade de medida',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.carbonBlack,
                      ),
                    ),
                    if (_selectedPreset != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceBackground,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                        ),
                        child: Text(
                          _selectedPreset!,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.carbonBlack,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _units.map((unitDef) {
                    final isSelected = _selectedUnit == unitDef.unit;
                    return ChoiceChip(
                      avatar: Icon(
                        unitDef.icon,
                        size: 16,
                        color: isSelected ? Colors.white : AppTheme.textSecondary,
                      ),
                      label: Text(
                        unitDef.label(AppLocalizations.of(context)),
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected ? Colors.white : AppTheme.carbonBlack,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppTheme.carbonBlack,
                      backgroundColor: AppTheme.surfaceCard,
                      side: BorderSide(
                        color: isSelected ? AppTheme.carbonBlack : AppTheme.borderHairline,
                        width: 1.0,
                      ),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      onSelected: (_) => _onUnitSelected(unitDef.unit),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceBackground,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                  ),
                  child: _buildUnitContent(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 4. Price Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.borderHairline, width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.priceLabel.toUpperCase(),
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: AppTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.carbonBlack,
                  ),
                  decoration: InputDecoration(
                    prefixText: 'R\$ ',
                    prefixStyle: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.carbonBlack,
                    ),
                    hintText: '0,00',
                    hintStyle: const TextStyle(color: AppTheme.textMuted),
                    filled: true,
                    fillColor: AppTheme.surfaceCard,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: const BorderSide(color: AppTheme.carbonBlack, width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnitContent() {
    if (_selectedUnit == PackagingUnit.none) {
      return const Row(
        children: [
          Icon(Icons.info_outline, color: AppTheme.textMuted, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Nenhum tamanho definido (o item será contado apenas por unidades).',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
        ],
      );
    }

    if (_selectedUnit == PackagingUnit.other) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Digite o tamanho ou medida da embalagem:',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.carbonBlack,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _quantityLabelController,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.carbonBlack,
            ),
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context).quantityLabelHint,
              hintStyle: const TextStyle(color: AppTheme.textMuted),
              filled: true,
              fillColor: AppTheme.surfaceCard,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: AppTheme.carbonBlack, width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              suffixIcon: _quantityLabelController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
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
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              AppLocalizations.of(context).unitCommonSizes(def.label(AppLocalizations.of(context))),
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.carbonBlack,
              ),
            ),
            if (_selectedPreset != null)
              Text(
                'Selecionado: $_selectedPreset',
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.carbonBlack,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: def.presets.map((preset) {
            final isSelected = _selectedPreset == preset;
            return ChoiceChip(
              label: Text(
                preset,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? Colors.white : AppTheme.carbonBlack,
                ),
              ),
              selected: isSelected,
              selectedColor: AppTheme.carbonBlack,
              backgroundColor: AppTheme.surfaceCard,
              side: BorderSide(
                color: isSelected ? AppTheme.carbonBlack : AppTheme.borderHairline,
                width: 1.0,
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              showCheckmark: isSelected,
              checkmarkColor: Colors.white,
              onSelected: (_) => _onPresetSelected(preset),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _locationTile(String key, String label, IconData icon) {
    final isSelected = _location == key;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _location = key),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.carbonBlack : AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppTheme.carbonBlack : AppTheme.borderHairline,
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? Colors.white : AppTheme.carbonBlack,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
