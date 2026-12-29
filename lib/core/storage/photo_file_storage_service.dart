import 'dart:io';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Persists captured, compressed, and annotated photos inside the app's durable
/// documents directory so temporary OS camera cache cleanup never breaks saved records.
class PhotoFileStorageService {
  static const String _photoFolderName = 'safesite_photos';

  Future<Directory> _ensurePhotosDirectory() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final photosDir = Directory(p.join(docsDir.path, _photoFolderName));
    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }
    return photosDir;
  }

  /// Copies [sourcePath] into the persistent app photo directory and returns
  /// the new permanent file path.
  Future<String> persistImageFile(
    String sourcePath, {
    required String recordId,
  }) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw const FileSystemException('找不到選取的照片檔案，請重新拍攝或選擇。');
    }

    final photosDir = await _ensurePhotosDirectory();
    final ext = p.extension(sourcePath).toLowerCase();
    final safeExt =
        (ext == '.jpg' || ext == '.jpeg' || ext == '.png' || ext == '.webp')
        ? ext
        : '.jpg';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final destFileName = '${recordId}_$timestamp$safeExt';
    final destPath = p.join(photosDir.path, destFileName);

    final copied = await sourceFile.copy(destPath);
    return copied.path;
  }

  /// Writes sanitized/compressed or annotated bytes directly into the persistent directory.
  Future<String> persistImageBytes(
    Uint8List bytes, {
    required String recordId,
    required String suffix,
    String ext = '.jpg',
  }) async {
    final photosDir = await _ensurePhotosDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final safeSuffix = suffix.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
    final destPath = p.join(
      photosDir.path,
      '${recordId}_${safeSuffix}_$timestamp$ext',
    );
    final file = File(destPath);
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  /// Deletes a locally persisted photo file if it lives inside our app folder.
  Future<void> deletePersistedImageIfOwned(String imagePath) async {
    if (imagePath.isEmpty || imagePath.startsWith('assets/')) return;
    try {
      final photosDir = await _ensurePhotosDirectory();
      final normalizedDir = p.normalize(photosDir.path);
      final normalizedFile = p.normalize(imagePath);
      if (p.isWithin(normalizedDir, normalizedFile)) {
        final file = File(normalizedFile);
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (_) {
      // Ignore cleanup failures so record deletion is never blocked.
    }
  }
}
