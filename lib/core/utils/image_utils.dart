import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:seaward/core/constants/app_constants.dart';

/// Image processing utility implementing SRS FR-08 & FR-09:
/// - Validate JPG/PNG and input size <= 10 MB
/// - Resize longest edge to max 1280 pixels
/// - Re-encode as clean JPEG (target <= 1 MB)
/// - Remove EXIF metadata (including GPS coordinates)
class ImageUtils {
  ImageUtils._();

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

  /// Processes and compresses image file:
  /// 1. Decodes image (stripping EXIF metadata implicitly)
  /// 2. Scales longest dimension to max 1280px if larger
  /// 3. Encodes to JPEG with progressive quality optimization (target <= 1 MB)
  /// 4. Writes to target destination file
  static Future<File> compressAndStripExif({
    required File inputFile,
    required String targetPath,
  }) async {
    final rawBytes = await inputFile.readAsBytes();
    final decodedImage = img.decodeImage(rawBytes);

    if (decodedImage == null) {
      throw Exception('Gagal memproses gambar. Format berkas rusak atau tidak didukung.');
    }

    // 1. Resize if longest side exceeds 1280px
    img.Image processed = decodedImage;
    final int width = decodedImage.width;
    final int height = decodedImage.height;
    const int maxDim = AppConstants.maxImageDimension;

    if (width > maxDim || height > maxDim) {
      if (width >= height) {
        processed = img.copyResize(decodedImage, width: maxDim);
      } else {
        processed = img.copyResize(decodedImage, height: maxDim);
      }
    }

    // 2. Encode to clean JPEG without EXIF metadata
    // Start with quality 85 and step down if size > 1 MB
    int quality = 85;
    List<int> jpegBytes = img.encodeJpg(processed, quality: quality);

    while (jpegBytes.length > AppConstants.maxCompressedSizeBytes && quality > 40) {
      quality -= 10;
      jpegBytes = img.encodeJpg(processed, quality: quality);
    }

    // 3. Write processed file
    final targetFile = File(targetPath);
    await targetFile.parent.create(recursive: true);
    await targetFile.writeAsBytes(jpegBytes, flush: true);

    return targetFile;
  }
}
