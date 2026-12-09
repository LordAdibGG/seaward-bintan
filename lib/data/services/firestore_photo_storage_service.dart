import 'dart:convert';
import 'dart:io';
import 'package:uuid/uuid.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/core/utils/image_utils.dart';
import 'package:seaward/data/services/cloudinary_service.dart';

/// Firestore Inline Photo Storage Service (100% Free - Firebase Spark Tier)
/// 
/// Compresses images, strips EXIF, and stores photo as optimized Base64
/// directly in Cloud Firestore (FotoLaporan document).
/// No Firebase Storage billing (Blaze) or Cloudinary account required.
class FirestorePhotoStorageService implements ICloudinaryService {
  @override
  Future<CloudinaryUploadResult> uploadPhoto({
    required File imageFile,
    void Function(double progress)? onProgress,
  }) async {
    // 1. Validate raw file size & extension (FR-08)
    final validationError = ImageUtils.validateRawImageFile(imageFile);
    if (validationError != null) {
      throw ValidationException(validationError);
    }

    onProgress?.call(0.2);

    // 2. Compress and strip EXIF (FR-09)
    final tempDirPath = Directory.systemTemp.path;
    final randomId = const Uuid().v4();
    final tempCompressedPath = '$tempDirPath/seaward_compressed_$randomId.jpg';

    final compressedFile = await ImageUtils.compressAndStripExif(
      inputFile: imageFile,
      targetPath: tempCompressedPath,
    );

    onProgress?.call(0.6);

    try {
      // 3. Read compressed bytes and convert to Base64 data URI
      final bytes = await compressedFile.readAsBytes();
      final base64String = base64Encode(bytes);
      final dataUri = 'data:image/jpeg;base64,$base64String';
      final publicId = 'photo_${const Uuid().v4()}';

      onProgress?.call(1.0);

      return CloudinaryUploadResult(
        secureUrl: dataUri,
        publicId: publicId,
        deleteToken: publicId,
      );
    } catch (e) {
      throw CloudinaryUploadException('Gagal memproses foto untuk Firestore: $e');
    } finally {
      // Clean up compressed temp file
      if (compressedFile.existsSync()) {
        try {
          await compressedFile.delete();
        } catch (_) {}
      }
    }
  }

  @override
  Future<bool> deleteByToken(String deleteToken) async {
    // Foto tersimpan langsung di dalam Firestore document yang akan dihapus via batch
    return true;
  }
}
