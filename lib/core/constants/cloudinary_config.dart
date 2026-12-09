/// Cloudinary configuration for photo uploads.
/// 
/// SECURITY NOTES (SRS NFR-06, R17):
/// - Uses unsigned upload preset with strict restrictions
/// - API secret is NEVER stored in the app
/// - Upload folder is fixed to prevent misuse
/// - Only image formats are allowed
/// - Random file names are generated
/// - Overwrite is disabled
/// - Delete token is used for immediate cleanup of failed uploads
class CloudinaryConfig {
  CloudinaryConfig._();

  // TODO: Replace with your actual Cloudinary configuration
  static const String cloudName = 'YOUR_CLOUD_NAME';
  static const String uploadPreset = 'YOUR_UNSIGNED_UPLOAD_PRESET';
  
  /// Upload URL for REST API
  static String get uploadUrl =>
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload';

  /// Destroy URL for deleting via delete token
  static String get destroyUrl =>
      'https://api.cloudinary.com/v1_1/$cloudName/delete_by_token';

  /// Fixed folder for all report photos
  static const String uploadFolder = 'seaward_reports';

  /// Allowed resource types
  static const String resourceType = 'image';

  /// Configuration for the unsigned upload preset (set up in Cloudinary Dashboard):
  /// - Signing Mode: Unsigned
  /// - Folder: seaward_reports (fixed)
  /// - Allowed Formats: jpg, png, jpeg
  /// - Max File Size: 1,100,000 bytes (1 MB + buffer after compression)
  /// - Use Filename: false
  /// - Unique Filename: true
  /// - Overwrite: false
  /// - Delivery Type: upload
  /// - Access Mode: public
  /// 
  /// IMPORTANT: The preset must be created in the Cloudinary Dashboard.
  /// Go to Settings > Upload > Upload presets > Add upload preset
  
  /// Build upload request parameters
  static Map<String, String> buildUploadParams(String fileName) {
    return {
      'upload_preset': uploadPreset,
      'folder': uploadFolder,
      'resource_type': resourceType,
      'public_id': fileName,
    };
  }
}
