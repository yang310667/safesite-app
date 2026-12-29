import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;
import '../config/app_config.dart';

class PhotoValidationException implements Exception {
  final String message;
  const PhotoValidationException(this.message);

  @override
  String toString() => message;
}

class ProcessedPhotoResult {
  final Uint8List bytes;
  final int width;
  final int height;
  final int fileSize;
  final String sha256Hash;
  final String mimeType;

  const ProcessedPhotoResult({
    required this.bytes,
    required this.width,
    required this.height,
    required this.fileSize,
    required this.sha256Hash,
    this.mimeType = 'image/jpeg',
  });
}

/// Validates, rotates, resizes (max 1920px long edge), compresses to JPEG,
/// and strips unnecessary EXIF personal/GPS metadata by clean pixel re-encoding.
class PhotoImageProcessor {
  const PhotoImageProcessor._();

  static ProcessedPhotoResult processImageBytes(
    Uint8List rawBytes, {
    int rotationDegrees = 0,
    int maxLongEdgePx = PhotoUploadPolicy.maxLongEdgePx,
    int jpegQuality = PhotoUploadPolicy.jpegQuality,
    int maxFileSizeBytes = PhotoUploadPolicy.maxFileSizeBytes,
  }) {
    if (rawBytes.isEmpty) {
      throw const PhotoValidationException('影像檔案為空，無法處理。');
    }

    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) {
      throw const PhotoValidationException(
        '無法辨識的影像格式，請選擇有效的 JPEG、PNG 或 WebP 照片。',
      );
    }

    // Bake camera orientation into pixels so subsequent strip of EXIF keeps upright orientation.
    var working = img.bakeOrientation(decoded);

    final normalizedRot = ((rotationDegrees % 360) + 360) % 360;
    if (normalizedRot != 0) {
      working = img.copyRotate(working, angle: normalizedRot);
    }

    // Resize proportionally only if long edge exceeds configured limit (default 1920px).
    final longEdge = working.width > working.height
        ? working.width
        : working.height;
    if (longEdge > maxLongEdgePx) {
      if (working.width >= working.height) {
        working = img.copyResize(
          working,
          width: maxLongEdgePx,
          interpolation: img.Interpolation.average,
        );
      } else {
        working = img.copyResize(
          working,
          height: maxLongEdgePx,
          interpolation: img.Interpolation.average,
        );
      }
    }

    // Re-encode clean pixel buffer to JPEG — automatically strips EXIF GPS & personal metadata.
    var quality = jpegQuality;
    var encoded = Uint8List.fromList(img.encodeJpg(working, quality: quality));

    // Gently reduce quality if needed, while keeping >= 72 so field safety details remain crisp.
    while (encoded.lengthInBytes > maxFileSizeBytes && quality > 72) {
      quality -= 6;
      encoded = Uint8List.fromList(img.encodeJpg(working, quality: quality));
    }

    if (encoded.lengthInBytes > maxFileSizeBytes) {
      final mb = (encoded.lengthInBytes / (1024 * 1024)).toStringAsFixed(2);
      final limitMb = (maxFileSizeBytes / (1024 * 1024)).toStringAsFixed(0);
      throw PhotoValidationException(
        '照片壓縮後仍達 $mb MB，超過單張上限 $limitMb MB，請重新拍攝或裁切後再試。',
      );
    }

    final hash = sha256.convert(encoded).toString();
    return ProcessedPhotoResult(
      bytes: encoded,
      width: working.width,
      height: working.height,
      fileSize: encoded.lengthInBytes,
      sha256Hash: hash,
      mimeType: 'image/jpeg',
    );
  }

  static String computeSha256(Uint8List bytes) {
    return sha256.convert(bytes).toString();
  }
}
