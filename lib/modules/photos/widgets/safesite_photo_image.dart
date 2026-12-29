import 'dart:io';
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

/// Renders either a bundled Demo asset image or a locally persisted file image.
/// Uses optional [cacheWidth] so thumbnail grids decode small bitmaps cleanly
/// without memory spikes or scroll jank on large camera photos.
class SafeSitePhotoImage extends StatelessWidget {
  final String imagePath;
  final bool isAssetImage;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int? cacheWidth;

  const SafeSitePhotoImage({
    super.key,
    required this.imagePath,
    required this.isAssetImage,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.cacheWidth,
  });

  @override
  Widget build(BuildContext context) {
    if (imagePath.isEmpty) return _placeholder();

    if (isAssetImage || imagePath.startsWith('assets/')) {
      return Image.asset(
        imagePath,
        fit: fit,
        width: width,
        height: height,
        cacheWidth: cacheWidth,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }

    final file = File(imagePath);
    return Image.file(
      file,
      fit: fit,
      width: width,
      height: height,
      cacheWidth: cacheWidth,
      errorBuilder: (_, _, _) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: AppColors.surfaceSubtle,
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            color: AppColors.textMuted,
            size: 28,
          ),
          SizedBox(height: 4),
          Text(
            '無法載入影像',
            style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
