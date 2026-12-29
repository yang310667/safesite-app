import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../data/models/photo_record_model.dart';
import 'widgets/safesite_photo_image.dart';

class PhotoFullscreenView extends StatelessWidget {
  final PhotoRecord record;
  final String? overrideImagePath;
  final bool? overrideIsAsset;

  const PhotoFullscreenView({
    super.key,
    required this.record,
    this.overrideImagePath,
    this.overrideIsAsset,
  });

  @override
  Widget build(BuildContext context) {
    final formattedTime = DateFormat(
      'yyyy/MM/dd HH:mm',
    ).format(record.capturedAt);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        title: Text(
          record.photoCode,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.5,
                child: Center(
                  child: SafeSitePhotoImage(
                    imagePath: overrideImagePath ?? record.imagePath,
                    isAssetImage: overrideIsAsset ?? record.isAssetImage,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            Container(
              width: double.infinity,
              color: Colors.black87,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${record.workZone} · ${record.category.label} · $formattedTime',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
