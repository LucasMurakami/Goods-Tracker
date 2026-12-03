import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/core/widgets/market_ui.dart';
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
    final photo = await imageService.pickOrTakePhoto(context: context, allowRemove: draft.photoPath != null);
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
      // Confirmation view (AC2.5 & AC7.2): the product as the store knows it,
      // big, with the two ways to fix it underneath.
      return StepScaffold(
        title: l10n.productConfirmTitle,
        subtitle: l10n.productConfirmSubtitle,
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
            _ProductHero(draft: draft, onPhotoTap: _pickPhoto),
            if (draft.lastPriceCents != null && draft.lastPriceDate != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.history_rounded, color: AppTheme.statusAttention, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Última vez: R\$ ${(draft.lastPriceCents! / 100).toStringAsFixed(2).replaceAll('.', ',')} em ${draft.lastPriceDate!.day.toString().padLeft(2, '0')}/${draft.lastPriceDate!.month.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.statusAttention,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            formSectionGap,
            CategorySelectorCard(
              categoryKey: draft.categoryKey,
              label: l10n.categoryLabel,
              onTap: () => _openCategorySheet(context, draft.categoryKey),
            ),
            formSectionGap,
            _QuietAction(
              icon: Icons.edit_outlined,
              label: 'Corrigir nome ou marca',
              onTap: () {
                setState(() {
                  _isEditing = true;
                  _nameController.text = draft.name;
                  _brandController.text = draft.brand ?? '';
                });
              },
            ),
            const SizedBox(height: 10),
            _QuietAction(
              icon: draft.photoPath != null ? Icons.photo_camera_back_outlined : Icons.add_a_photo_outlined,
              // "(opcional)" is implied by its place under the main choice.
              label: (draft.photoPath != null ? l10n.productPhotoChange : l10n.productPhotoAdd).replaceAll(
                ' (opcional)',
                '',
              ),
              onTap: _pickPhoto,
            ),
          ],
        ),
      );
    }

    // Manual input / Edit view: name first (the only thing required), then
    // the optional extras in order of usefulness.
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormSection(
            title: l10n.productNameLabel,
            child: TextField(
              controller: _nameController,
              autofocus: _nameController.text.isEmpty,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (_nameController.text.trim().isNotEmpty) _continueFromManual();
              },
              style: _inputStyle,
              decoration: InputDecoration(hintText: l10n.productNameHint),
              onChanged: (text) {
                _suggestCategory(text);
                setState(() {});
              },
            ),
          ),
          formSectionGap,
          CategorySelectorCard(
            categoryKey: draft.categoryKey,
            label: l10n.categoryLabel,
            helperText: _categoryWasGuessed ? l10n.categorySuggested : null,
            onTap: () => _openCategorySheet(context, draft.categoryKey),
          ),
          formSectionGap,
          FormSection(
            title: l10n.productBrandLabel,
            child: TextField(
              controller: _brandController,
              textCapitalization: TextCapitalization.words,
              style: _inputStyle,
              decoration: InputDecoration(hintText: l10n.productBrandHint),
            ),
          ),
          formSectionGap,
          FormSection(
            title: l10n.productPhotoOptional,
            child: _PhotoPickerRow(
              draft: draft,
              onTap: _pickPhoto,
              title: draft.photoPath != null ? l10n.productPhotoAdded : 'Tire uma foto ou escolha da galeria',
              action: draft.photoPath != null ? 'Alterar' : 'Adicionar',
            ),
          ),
        ],
      ),
    );
  }
}

const _inputStyle = TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 18, color: AppTheme.textPrimary);

/// The product as it will appear in the pantry: photo, name, brand, size.
class _ProductHero extends StatelessWidget {
  final AddProductDraft draft;
  final VoidCallback onPhotoTap;

  const _ProductHero({required this.draft, required this.onPhotoTap});

  @override
  Widget build(BuildContext context) {
    final brand = draft.brand?.trim() ?? '';
    final size = draft.quantityLabel?.trim() ?? '';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppTheme.surfaceSunken, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          _ThumbWithCamera(draft: draft, size: 88, onTap: onPhotoTap),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  draft.name,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    color: AppTheme.textPrimary,
                  ),
                ),
                if (brand.isNotEmpty || size.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    [brand, size].where((p) => p.isNotEmpty).join(' · '),
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 17,
                      height: 1.3,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThumbWithCamera extends StatelessWidget {
  final AddProductDraft draft;
  final double size;
  final VoidCallback onTap;

  const _ThumbWithCamera({required this.draft, required this.size, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ProductThumb(
            imageUrl: draft.imageUrl,
            photoPath: draft.photoPath,
            categoryKey: draft.categoryKey,
            size: size,
            borderRadius: 16,
          ),
          Positioned(
            bottom: -4,
            right: -4,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.carbonBlack,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(Icons.camera_alt_rounded, size: 16, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Grey row that opens the camera / gallery picker for the product photo.
class _PhotoPickerRow extends StatelessWidget {
  final AddProductDraft draft;
  final VoidCallback onTap;
  final String title;
  final String action;

  const _PhotoPickerRow({required this.draft, required this.onTap, required this.title, required this.action});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceCardTinted,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            children: [
              ProductThumb(
                imageUrl: draft.imageUrl,
                photoPath: draft.photoPath,
                categoryKey: draft.categoryKey,
                size: 56,
                borderRadius: 12,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 16,
                    height: 1.3,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  action,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.brandRed,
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

/// Secondary fix-it action: grey, full width, icon + label on the left, so it
/// reads as an option and never as a second "continue" button.
class _QuietAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuietAction({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceCardTinted,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 24, color: AppTheme.textPrimary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 26, color: AppTheme.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
