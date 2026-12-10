import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:seaward/core/constants/app_constants.dart';

class _CompressParams {
  final Uint8List rawBytes;
  final int maxDimension;
  final int maxTargetBytes;

  const _CompressParams({
    required this.rawBytes,
    required this.maxDimension,
    required this.maxTargetBytes,
  });
}

Uint8List _compressImageInIsolate(_CompressParams params) {
  final decoded = img.decodeImage(params.rawBytes);
  if (decoded == null) {
    throw Exception(
      'Gagal memproses gambar. Format berkas rusak atau tidak didukung.',
    );
  }

  var maxDim = params.maxDimension;
  img.Image processed = decoded;
  if (decoded.width > maxDim || decoded.height > maxDim) {
    processed = decoded.width >= decoded.height
        ? img.copyResize(decoded, width: maxDim)
        : img.copyResize(decoded, height: maxDim);
  }

  int quality = 80;
  List<int> jpegBytes = img.encodeJpg(processed, quality: quality);

  while (jpegBytes.length > params.maxTargetBytes && quality > 25) {
    quality -= 10;
    jpegBytes = img.encodeJpg(processed, quality: quality);
  }

  // Jika foto sangat detail dan masih melebihi batas, perkecil dimensi bertahap
  while (jpegBytes.length > params.maxTargetBytes && maxDim > 480) {
    maxDim = (maxDim * 0.75).round();
    processed = processed.width >= processed.height
        ? img.copyResize(processed, width: maxDim)
        : img.copyResize(processed, height: maxDim);
    jpegBytes = img.encodeJpg(processed, quality: quality);
  }

  if (jpegBytes.length > params.maxTargetBytes) {
    throw Exception(
      'Ukuran foto setelah kompresi (${(jpegBytes.length / 1024).round()} KB) melebihi batas aman penyimpanan.',
    );
  }

  return Uint8List.fromList(jpegBytes);
}

/// Image processing utility implementing SRS FR-08 & FR-09:
/// - Validate JPG/PNG and input size <= 10 MB
/// - Resize longest edge to max 1280 pixels
/// - Re-encode as clean JPEG in background isolate (strips EXIF & prevents UI jank)
/// - Guarantee <= 180 KB binary (~240 KB Base64) so 3 photos inside LaporanPublik
///   always remain safely under Firestore's 1 MiB document limit.
class ImageUtils {
  ImageUtils._();

  static const int maxInlineFirestorePhotoBytes = 180 * 1024;

  /// Validates format and size before compression
  static String? validateRawImageFile(File file) {
    if (!file.existsSync()) {
      return 'Berkas foto tidak ditemukan';
    }

    final ext = p.extension(file.path).replaceAll('.', '').toLowerCase();
    if (!AppConstants.allowedPhotoFormats.contains(ext)) {
      return 'Format berkas harus JPG, JPEG, atau PNG (ditemukan: .$ext)';
    }

    final sizeBytes = file.lengthSync();
    if (sizeBytes > AppConstants.maxPhotoSizeBytes) {
      final sizeMb = (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
      return 'Ukuran berkas ($sizeMb MB) melebihi batas maksimal 10 MB sebelum kompresi';
    }

    return null;
  }

  /// Processes and compresses image file off the main UI isolate
  static Future<File> compressAndStripExif({
    required File inputFile,
    required String targetPath,
    int maxTargetBytes = maxInlineFirestorePhotoBytes,
  }) async {
    final rawBytes = await inputFile.readAsBytes();
    final compressedBytes = await compute(
      _compressImageInIsolate,
      _CompressParams(
        rawBytes: rawBytes,
        maxDimension: AppConstants.maxImageDimension,
        maxTargetBytes: maxTargetBytes,
      ),
    );

    final targetFile = File(targetPath);
    await targetFile.parent.create(recursive: true);
    await targetFile.writeAsBytes(compressedBytes, flush: true);

    return targetFile;
  }
}
