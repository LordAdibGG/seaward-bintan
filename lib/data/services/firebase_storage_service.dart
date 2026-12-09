import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/core/utils/image_utils.dart';
import 'package:seaward/data/services/cloudinary_service.dart';

/// Firebase Storage implementation for photo uploads (SRS FR-08, FR-09, NFR-20)
class FirebaseStorageService implements ICloudinaryService {
  final FirebaseStorage _storage;

  FirebaseStorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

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

    // 2. Compress and strip EXIF (FR-09)
    final tempDirPath = Directory.systemTemp.path;
    final randomId = const Uuid().v4();
    final tempCompressedPath = '$tempDirPath/seaward_compressed_$randomId.jpg';

    final compressedFile = await ImageUtils.compressAndStripExif(
      inputFile: imageFile,
      targetPath: tempCompressedPath,
    );

    try {
      final fileName = 'report_${const Uuid().v4()}.jpg';
      final storagePath = 'seaward_reports/$fileName';
      final ref = _storage.ref().child(storagePath);

      final metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'uploaded_at': DateTime.now().toIso8601String(),
          'app': 'SeaWard',
        },
      );

      final uploadTask = ref.putFile(compressedFile, metadata);

      if (onProgress != null) {
        uploadTask.snapshotEvents.listen((taskSnapshot) {
          final total = taskSnapshot.totalBytes;
          if (total > 0) {
            final progress = taskSnapshot.bytesTransferred / total;
            onProgress(progress.clamp(0.0, 1.0));
          }
        });
      }

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      return CloudinaryUploadResult(
        secureUrl: downloadUrl,
        publicId: storagePath,
        deleteToken: storagePath,
      );
    } on FirebaseException catch (e) {
      throw CloudinaryUploadException(
        'Gagal mengunggah foto ke Firebase Storage (${e.code}): ${e.message}',
      );
    } catch (e) {
      throw CloudinaryUploadException('Terjadi kesalahan saat mengunggah foto: $e');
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
    try {
      final ref = _storage.ref().child(deleteToken);
      await ref.delete();
      return true;
    } catch (_) {
      return false;
    }
  }
}
