import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';

class ProductThumb extends StatelessWidget {
  final String? imageUrl;
  final String? photoPath;
  final String? categoryKey;
  final double size;
  final double borderRadius;

  const ProductThumb({
    super.key,
    this.imageUrl,
    this.photoPath,
    this.categoryKey,
    this.size = 58,
    this.borderRadius = 14,
  });

  static IconData getCategoryIcon(String? categoryKey) => AppCategories.iconFor(categoryKey);

  static Color getCategoryColor(String? categoryKey) => AppCategories.colorFor(categoryKey);

  @override
  Widget build(BuildContext context) {
    final catColor = getCategoryColor(categoryKey);
    final catIcon = getCategoryIcon(categoryKey);

    final isFullWidth = size == double.infinity;

    Widget fallback() {
      return Container(
        width: isFullWidth ? double.infinity : size,
        height: isFullWidth ? double.infinity : size,
        decoration: BoxDecoration(
          color: catColor.withValues(alpha: isFullWidth ? 0.08 : 0.12),
          borderRadius: BorderRadius.circular(isFullWidth ? 0 : borderRadius),
          border: isFullWidth ? null : Border.all(color: catColor.withValues(alpha: 0.3), width: 1.5),
        ),
        child: Center(
          child: Icon(catIcon, size: isFullWidth ? 56 : size * 0.55, color: catColor.withValues(alpha: isFullWidth ? 0.6 : 1.0)),
        ),
      );
    }

    Widget buildImage(Widget child) {
      if (isFullWidth) {
        return Stack(
          fit: StackFit.expand,
          children: [
            child,
            // Subtle category color tint overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    catColor.withValues(alpha: 0.06),
                    Colors.transparent,
                    catColor.withValues(alpha: 0.04),
                  ],
                ),
              ),
            ),
          ],
        );
      }
      return child;
    }

    // 1. User photo takes highest priority over API imageUrl
    if (photoPath != null && photoPath!.trim().isNotEmpty) {
      final file = File(photoPath!.trim());
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(isFullWidth ? 0 : borderRadius),
          child: buildImage(
            Image.file(
              file,
              key: ValueKey(photoPath!.trim()),
              width: isFullWidth ? double.infinity : size,
              height: isFullWidth ? double.infinity : size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (context, error, stackTrace) => fallback(),
            ),
          ),
        );
      }
    }

    // 2. Fallback to API / remote image URL
    if (imageUrl != null && imageUrl!.trim().isNotEmpty && imageUrl!.startsWith('http')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(isFullWidth ? 0 : borderRadius),
        child: buildImage(
          CachedNetworkImage(
            imageUrl: imageUrl!.trim(),
            width: isFullWidth ? double.infinity : size,
            height: isFullWidth ? double.infinity : size,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              width: isFullWidth ? double.infinity : size,
              height: isFullWidth ? double.infinity : size,
              color: Colors.grey.shade100,
              child: const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            errorWidget: (context, url, error) => fallback(),
          ),
        ),
      );
    }

    return fallback();
  }
}
