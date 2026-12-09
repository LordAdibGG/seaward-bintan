import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import 'package:seaward/core/constants/cloudinary_config.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/core/utils/image_utils.dart';

class CloudinaryUploadResult {
  final String secureUrl;
  final String publicId; // id_berkas
  final String? deleteToken;

  const CloudinaryUploadResult({
    required this.secureUrl,
    required this.publicId,
    this.deleteToken,
  });
}

abstract class ICloudinaryService {
  Future<CloudinaryUploadResult> uploadPhoto({
    required File imageFile,
    void Function(double progress)? onProgress,
  });
  Future<bool> deleteByToken(String deleteToken);
}

class CloudinaryService implements ICloudinaryService {
  final http.Client _httpClient;

  CloudinaryService({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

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
      final uri = Uri.parse(CloudinaryConfig.uploadUrl);
      final request = http.MultipartRequest('POST', uri);

      // Generate random file name to prevent collision and guessing (R08)
      final publicId = 'report_${const Uuid().v4()}';
      final params = CloudinaryConfig.buildUploadParams(publicId);

      params.forEach((key, value) {
        request.fields[key] = value;
      });

      // Attach file
      final multipartFile = await http.MultipartFile.fromPath(
        'file',
        compressedFile.path,
      );
      request.files.add(multipartFile);

      onProgress?.call(0.2);

      final streamedResponse = await _httpClient.send(request);
      final response = await http.Response.fromStream(streamedResponse);

      onProgress?.call(1.0);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final secureUrl = data['secure_url'] as String;
        final resPublicId = data['public_id'] as String;
        final deleteToken = data['delete_token'] as String?;

        return CloudinaryUploadResult(
          secureUrl: secureUrl,
          publicId: resPublicId,
          deleteToken: deleteToken,
        );
      } else {
        throw CloudinaryUploadException(
          'Gagal mengunggah foto ke Cloudinary (Status: ${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      if (e is AppException) rethrow;
      throw CloudinaryUploadException('Terjadi kesalahan saat mengunggah foto: $e');
    } finally {
      // Clean up temporary local compressed file
      if (compressedFile.existsSync()) {
        try {
          compressedFile.deleteSync();
        } catch (_) {}
      }
    }
  }

  @override
  Future<bool> deleteByToken(String deleteToken) async {
    try {
      final uri = Uri.parse(CloudinaryConfig.destroyUrl);
      final response = await _httpClient.post(
        uri,
        body: {'token': deleteToken},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['result'] == 'ok';
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
