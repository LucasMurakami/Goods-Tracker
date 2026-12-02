import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/services/image_picker_service.dart';
import 'package:dispensa_livre/core/widgets/product_thumb.dart';
import 'package:dispensa_livre/core/widgets/step_scaffold.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';
import 'package:dispensa_livre/features/categories/presentation/category_selection_sheet.dart';

class StepProductInfoScreen extends ConsumerStatefulWidget {
  const StepProductInfoScreen({super.key});

  @override
  ConsumerState<StepProductInfoScreen> createState() => _StepProductInfoScreenState();
}

class _StepProductInfoScreenState extends ConsumerState<StepProductInfoScreen> {
  late TextEditingController _nameController;
  late TextEditingController _brandController;
  bool _isEditing = false;

  void _handleClose() {
    ref.read(addProductControllerProvider.notifier).reset();
    context.go('/pantry');
  }

  Future<void> _pickPhoto() async {
    final imageService = ref.read(imagePickerServiceProvider);
    final draft = ref.read(addProductControllerProvider);
    final photo = await imageService.pickOrTakePhoto(
      context: context,
      allowRemove: draft.photoPath != null,
    );
    if (photo != null) {
      if (photo.isEmpty) {
        ref.read(addProductControllerProvider.notifier).setPhotoPath(null);
      } else {
        ref.read(addProductControllerProvider.notifier).setPhotoPath(photo);
      }
    }
  }

  /// True while the category shown was picked automatically from the name.
  bool _categoryWasGuessed = false;

  /// True once the user chose a category by hand: stop guessing from then on.
  bool _categoryChosenByUser = false;

  void _openCategorySheet(BuildContext context, String currentKey) {
    final l10n = AppLocalizations.of(context);
    CategorySelectionSheet.show(
      context: context,
      selectedCategoryKey: currentKey,
      includeAllOption: false,
      title: l10n.categoryLabel,
      subtitle: l10n.categorySheetSubtitle,
      onSelected: (key) {
        setState(() {
          _categoryChosenByUser = true;
          _categoryWasGuessed = false;
        });
        ref.read(addProductControllerProvider.notifier).setCategory(key);
      },
    );
  }

  /// Picks a category from the typed name ("Feijão" → grãos) so the user
  /// rarely needs the category sheet. Never overrides a manual choice.
  void _suggestCategory(String name) {
    if (_categoryChosenByUser) return;
    final guess = AppCategories.guessFromName(name);
    final notifier = ref.read(addProductControllerProvider.notifier);
    final current = ref.read(addProductControllerProvider).categoryKey;
    if (guess != null && guess != current) {
      notifier.setCategory(guess);
      _categoryWasGuessed = true;
    } else if (guess == null && _categoryWasGuessed) {
      notifier.setCategory('other');
      _categoryWasGuessed = false;
    }
  }

  void _continueFromManual() {
    final notifier = ref.read(addProductControllerProvider.notifier);
    notifier.setName(_nameController.text);
    notifier.setBrand(_brandController.text.trim().isEmpty ? null : _brandController.text.trim());
    context.push('/add/expiry');
  }

  @override
  void initState() {
    super.initState();
    final draft = ref.read(addProductControllerProvider);
    _nameController = TextEditingController(text: draft.name);
    _brandController = TextEditingController(text: draft.brand ?? '');
    _isEditing = draft.name.trim().isEmpty;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(addProductControllerProvider);

    if (!_isEditing && draft.name.trim().isNotEmpty) {
      // Confirmation view (AC2.5 & AC7.2)
      return StepScaffold(
        title: AppLocalizations.of(context).productConfirmTitle,
        subtitle: AppLocalizations.of(context).productConfirmSubtitle,
        step: 1,
        fallbackRoute: '/add',
        onClose: _handleClose,
        primaryActionLabel: l10n.btnConfirm,
        onPrimaryAction: () {
          context.push('/add/expiry');
        },
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Product identity card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.surfaceCard,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.borderHairline, width: 1.0),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: _pickPhoto,
                    child: Stack(
                      children: [
                        ProductThumb(
                          imageUrl: draft.imageUrl,
                          photoPath: draft.photoPath,
                          categoryKey: draft.categoryKey,
                          size: 76,
                          borderRadius: 8,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppTheme.carbonBlack,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 1.5),
                            ),
                            child: const Icon(Icons.camera_alt, size: 12, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          draft.name,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.carbonBlack,
                            height: 1.2,
                          ),
                        ),
                        if (draft.brand != null && draft.brand!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            draft.brand!,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (draft.quantityLabel != null && draft.quantityLabel!.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceBackground,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                                ),
                                child: Text(
                                  draft.quantityLabel!,
                                  style: const TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.carbonBlack,
                                  ),
                                ),
                              ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppCategories.colorFor(draft.categoryKey).withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: AppCategories.colorFor(draft.categoryKey).withValues(alpha: 0.3),
                                  width: 1.0,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    AppCategories.iconFor(draft.categoryKey),
                                    size: 14,
                                    color: AppCategories.colorFor(draft.categoryKey),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    AppCategories.labelFor(draft.categoryKey),
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppCategories.colorFor(draft.categoryKey),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Last price hint (AC7.2)
            if (draft.lastPriceCents != null && draft.lastPriceDate != null)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.statusAttentionBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.statusAttention.withValues(alpha: 0.4), width: 1.0),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.history, color: AppTheme.statusAttention, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Última vez: R\$ ${(draft.lastPriceCents! / 100).toStringAsFixed(2).replaceAll('.', ',')} em ${draft.lastPriceDate!.day.toString().padLeft(2, '0')}/${draft.lastPriceDate!.month.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.statusAttention,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Category selector
            CategorySelectorCard(
              categoryKey: draft.categoryKey,
              label: l10n.categoryLabel,
              onTap: () => _openCategorySheet(context, draft.categoryKey),
            ),
            const SizedBox(height: 20),

            // Edit button
            OutlinedButton.icon(
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(
                l10n.btnCorrect,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: AppTheme.carbonBlack,
                side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                setState(() {
                  _isEditing = true;
                  _nameController.text = draft.name;
                  _brandController.text = draft.brand ?? '';
                });
              },
            ),
            const SizedBox(height: 10),
            // Photo picker button
            OutlinedButton.icon(
              icon: Icon(
                draft.photoPath != null ? Icons.photo_camera_back_outlined : Icons.add_a_photo_outlined,
                size: 18,
              ),
              label: Text(
                draft.photoPath != null ? AppLocalizations.of(context).productPhotoChange : AppLocalizations.of(context).productPhotoAdd,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                foregroundColor: AppTheme.textSecondary,
                side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: _pickPhoto,
            ),
          ],
        ),
      );
    }

    // Manual input / Edit view
    final canContinue = _nameController.text.trim().isNotEmpty;
    return StepScaffold(
      title: l10n.stepProductTitle,
      subtitle: l10n.stepProductSubtitle,
      step: 1,
      fallbackRoute: '/add',
      onClose: _handleClose,
      onPrimaryAction: canContinue ? _continueFromManual : null,
      primaryActionLabel: l10n.btnContinue,
      primaryActionHint: l10n.stepProductHint,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Optional product photo picker card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.borderHairline, width: 1.0),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _pickPhoto,
                  child: Stack(
                    children: [
                      ProductThumb(
                        imageUrl: draft.imageUrl,
                        photoPath: draft.photoPath,
                        categoryKey: draft.categoryKey,
                        size: 56,
                        borderRadius: 8,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: AppTheme.carbonBlack,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1),
                          ),
                          child: const Icon(Icons.camera_alt, size: 11, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        draft.photoPath != null ? AppLocalizations.of(context).productPhotoAdded : AppLocalizations.of(context).productPhotoOptional,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.carbonBlack,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        draft.photoPath != null ? 'Toque para alterar ou remover' : 'Tire uma foto ou escolha da galeria',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _pickPhoto,
                  child: Text(
                    draft.photoPath != null ? 'Alterar' : '+ Foto',
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            l10n.productNameLabel.toUpperCase(),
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
            controller: _nameController,
            autofocus: _nameController.text.isEmpty,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              if (_nameController.text.trim().isNotEmpty) _continueFromManual();
            },
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.carbonBlack,
            ),
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context).productNameHint,
              hintStyle: const TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.normal),
              filled: true,
              fillColor: AppTheme.surfaceCard,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.carbonBlack, width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
            onChanged: (text) {
              _suggestCategory(text);
              setState(() {});
            },
          ),
          const SizedBox(height: 18),
          Text(
            l10n.productBrandLabel.toUpperCase(),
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
            controller: _brandController,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.carbonBlack,
            ),
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context).productBrandHint,
              hintStyle: const TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.normal),
              filled: true,
              fillColor: AppTheme.surfaceCard,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.carbonBlack, width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
          const SizedBox(height: 24),
          CategorySelectorCard(
            categoryKey: draft.categoryKey,
            label: l10n.categoryLabel,
            onTap: () => _openCategorySheet(context, draft.categoryKey),
          ),
          if (_categoryWasGuessed)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome_rounded, size: 18, color: AppTheme.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    l10n.categorySuggested,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
