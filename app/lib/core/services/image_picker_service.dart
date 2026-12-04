import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';

class ImagePickerService {
  final ImagePicker _picker;

  ImagePickerService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  Future<String?> pickOrTakePhoto({
    required BuildContext context,
    bool allowRemove = false,
  }) async {
    final l10n = AppLocalizations.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.productPhotoOptional,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: Text(l10n.photoTakeWithCamera),
                onTap: () => Navigator.pop(ctx, 'camera'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(l10n.photoChooseFromGallery),
                onTap: () => Navigator.pop(ctx, 'gallery'),
              ),
              if (allowRemove)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: Text(l10n.photoRemove, style: const TextStyle(color: Colors.red)),
                  onTap: () => Navigator.pop(ctx, 'remove'),
                ),
            ],
          ),
        ),
      ),
    );

    if (action == null) return null;
    if (action == 'remove') return '';

    final ImageSource source = action == 'camera' ? ImageSource.camera : ImageSource.gallery;

    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (picked == null) return null;

      try {
        final docsDir = await getApplicationDocumentsDirectory();
        final ext = p.extension(picked.path);
        final safeExt = ext.isNotEmpty ? ext : '.jpg';
        final uniqueName = 'prod_${DateTime.now().millisecondsSinceEpoch}$safeExt';
        final savedFile = await File(picked.path).copy(p.join(docsDir.path, uniqueName));
        return savedFile.path;
      } catch (_) {
        return picked.path;
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      return null;
    }
  }
}

final imagePickerServiceProvider = Provider<ImagePickerService>((ref) {
  return ImagePickerService();
});
