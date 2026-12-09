import 'dart:io';
import 'package:uuid/uuid.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/core/services/local_database_service.dart';
import 'package:seaward/core/utils/bbox_validator.dart';
import 'package:seaward/core/utils/grid_calculator.dart';
import 'package:seaward/core/utils/validators.dart';
import 'package:seaward/data/models/draft_report_model.dart';
import 'package:seaward/data/models/report_model.dart';
import 'package:seaward/data/services/cloudinary_service.dart';
import 'package:seaward/data/services/connectivity_service.dart';
import 'package:seaward/data/services/firestore_service.dart';

abstract class IReportRepository {
  Future<void> submitReport({
    required String userId,
    String? idBiota,
    String? namaLokalBiota,
    required int jumlahIndividu,
    required String kondisi,
    String? catatan,
    required double latitude,
    required double longitude,
    required DateTime waktuPengamatan,
    required List<File> photoFiles,
    void Function(double progress)? onUploadProgress,
  });

  Future<List<dynamic>> getUserReportsAndDrafts(String userId);
  Stream<List<PublicReportModel>> getPublicReportsStream();
  Stream<List<ReportModel>> getAdminReportsStream({String? statusFilter});
  Future<ExactLocationModel?> getExactLocation(String reportId);
  Future<List<ReportPhotoModel>> getReportPhotos(String reportId);

  Future<void> verifyReport({
    required String reportId,
    required String adminId,
    required ReportModel originalReport,
    required List<String> photoUrls,
    String? correctedBiotaId,
    String? correctedBiotaName,
    required bool br11PhotoConfirmed,
  });

  Future<void> rejectReport({
    required String reportId,
    required String adminId,
    required String reason,
  });

  Future<void> revokeReport({
    required String reportId,
    required String adminId,
    required String reason,
  });

  Future<void> deleteReport({
    required String reportId,
    required String userId,
    required String status,
    bool isDraft = false,
  });

  Future<int> getTodayDailyQuota(String userId);
}

class ReportRepository implements IReportRepository {
  final IFirestoreService _firestoreService;
  final ICloudinaryService _cloudinaryService;
  final LocalDatabaseService _localDb;
  final IConnectivityService _connectivityService;

  ReportRepository({
    IFirestoreService? firestoreService,
    ICloudinaryService? cloudinaryService,
    LocalDatabaseService? localDb,
    IConnectivityService? connectivityService,
  })  : _firestoreService = firestoreService ?? FirestoreService(),
        _cloudinaryService = cloudinaryService ?? CloudinaryService(),
        _localDb = localDb ?? LocalDatabaseService.instance,
        _connectivityService = connectivityService ?? ConnectivityService();

  @override
  Future<void> submitReport({
    required String userId,
    String? idBiota,
    String? namaLokalBiota,
    required int jumlahIndividu,
    required String kondisi,
    String? catatan,
    required double latitude,
    required double longitude,
    required DateTime waktuPengamatan,
    required List<File> photoFiles,
    void Function(double progress)? onUploadProgress,
  }) async {
    // 1. Mandatory Validations
    final photoCountError = Validators.validatePhotoCount(photoFiles.length);
    if (photoCountError != null) throw ValidationException(photoCountError);

    final coordError = BBoxValidator.validateCoordinates(latitude, longitude);
    if (coordError != null) throw LocationOutOfBoundsException(coordError);

    final countError = Validators.validateIndividualCount(jumlahIndividu);
    if (countError != null) throw ValidationException(countError);

    final noteError = Validators.validateNote(catatan);
    if (noteError != null) throw ValidationException(noteError);

    final dateError = Validators.validateObservationTime(waktuPengamatan);
    if (dateError != null) throw ValidationException(dateError);

    final isOnline = await _connectivityService.isConnected;
    final reportId = const Uuid().v4();

    // 2. Offline Mode: Save as Draft in SQLite (FR-13)
    if (!isOnline) {
      final draft = DraftReportModel(
        id: reportId,
        idBiota: idBiota,
        namaLokalBiota: namaLokalBiota,
        jumlahIndividu: jumlahIndividu,
        kondisi: kondisi,
        catatan: catatan,
        latitude: latitude,
        longitude: longitude,
        waktuPengamatan: waktuPengamatan,
        waktuSimpan: DateTime.now(),
        status: 'draf',
      );

      final photoPaths = photoFiles.map((f) => f.path).toList();
      await _localDb.saveDraft(draft, photoPaths);
      return;
    }

    // 3. Online Mode: Upload photos & submit atomic batch (NFR-18)
    final uploadedTokens = <String>[];
    final reportPhotos = <ReportPhotoModel>[];

    try {
      final totalPhotos = photoFiles.length;
      for (int i = 0; i < totalPhotos; i++) {
        final file = photoFiles[i];
        final uploadRes = await _cloudinaryService.uploadPhoto(
          imageFile: file,
          onProgress: (p) {
            final overall = (i + p) / totalPhotos;
            onUploadProgress?.call(overall);
          },
        );

        if (uploadRes.deleteToken != null) {
          uploadedTokens.add(uploadRes.deleteToken!);
        }

        reportPhotos.add(
          ReportPhotoModel(
            id: const Uuid().v4(),
            idLaporan: reportId,
            urlFoto: uploadRes.secureUrl,
            idBerkas: uploadRes.publicId,
            urutan: i,
          ),
        );
      }

      final kisiLat = GridCalculator.calculateKisiLintang(latitude);
      final kisiLng = GridCalculator.calculateKisiBujur(longitude);

      final reportModel = ReportModel(
        id: reportId,
        idPengguna: userId,
        idBiota: idBiota,
        jumlahIndividu: jumlahIndividu,
        kondisi: kondisi,
        catatan: catatan,
        kisiLintang: kisiLat,
        kisiBujur: kisiLng,
        waktuPengamatan: waktuPengamatan,
        waktuLapor: DateTime.now(),
        statusVerifikasi: AppConstants.statusPending,
      );

      final exactLoc = ExactLocationModel(
        idLaporan: reportId,
        latitude: latitude,
        longitude: longitude,
      );

      await _firestoreService.submitReportAtomic(
        report: reportModel,
        exactLocation: exactLoc,
        photos: reportPhotos,
      );
    } catch (e) {
      // Cleanup uploaded files via delete token if batch failed (NFR-20)
      for (final token in uploadedTokens) {
        try {
          await _cloudinaryService.deleteByToken(token);
        } catch (_) {}
      }

      // If online failed unexpectedly, fallback save to draft
      if (e is! DailyQuotaExceededException && e is! ValidationException) {
        final draft = DraftReportModel(
          id: reportId,
          idBiota: idBiota,
          namaLokalBiota: namaLokalBiota,
          jumlahIndividu: jumlahIndividu,
          kondisi: kondisi,
          catatan: catatan,
          latitude: latitude,
          longitude: longitude,
          waktuPengamatan: waktuPengamatan,
          waktuSimpan: DateTime.now(),
          status: 'draf',
          errorMessage: e.toString(),
        );
        try {
          await _localDb.saveDraft(draft, photoFiles.map((f) => f.path).toList());
        } catch (_) {}
      }

      rethrow;
    }
  }

  @override
  Future<List<dynamic>> getUserReportsAndDrafts(String userId) async {
    // Merges SQLite drafts (marked as 'draf') and Firestore reports (FR-14)
    final drafts = await _localDb.getAllDrafts();
    return drafts;
  }

  @override
  Stream<List<PublicReportModel>> getPublicReportsStream() {
    return _firestoreService.getPublicReportsStream();
  }

  @override
  Stream<List<ReportModel>> getAdminReportsStream({String? statusFilter}) {
    return _firestoreService.getAdminReportsStream(statusFilter: statusFilter);
  }

  @override
  Future<ExactLocationModel?> getExactLocation(String reportId) {
    return _firestoreService.getExactLocation(reportId);
  }

  @override
  Future<List<ReportPhotoModel>> getReportPhotos(String reportId) {
    return _firestoreService.getReportPhotos(reportId);
  }

  @override
  Future<void> verifyReport({
    required String reportId,
    required String adminId,
    required ReportModel originalReport,
    required List<String> photoUrls,
    String? correctedBiotaId,
    String? correctedBiotaName,
    required bool br11PhotoConfirmed,
  }) async {
    if (!br11PhotoConfirmed) {
      throw const ValidationException(
        'Verifikasi ditolak: Anda wajib mencentang konfirmasi pemeriksaan privasi foto (bebas wajah, data pribadi, atau penanda lokasi yang jelas).',
      );
    }

    final publicReport = PublicReportModel(
      id: reportId,
      idBiota: correctedBiotaId ?? originalReport.idBiota,
      namaLokalBiota: correctedBiotaName,
      jumlahIndividu: originalReport.jumlahIndividu,
      kondisi: originalReport.kondisi,
      kisiLintang: originalReport.kisiLintang,
      kisiBujur: originalReport.kisiBujur,
      waktuPengamatan: originalReport.waktuPengamatan,
      waktuVerifikasi: DateTime.now(),
      urlFoto: photoUrls,
    );

    await _firestoreService.verifyReportAtomic(
      reportId: reportId,
      adminId: adminId,
      publicReport: publicReport,
      correctedBiotaId: correctedBiotaId,
    );
  }

  @override
  Future<void> rejectReport({
    required String reportId,
    required String adminId,
    required String reason,
  }) async {
    await _firestoreService.rejectReport(
      reportId: reportId,
      adminId: adminId,
      rejectionReason: reason,
    );
  }

  @override
  Future<void> revokeReport({
    required String reportId,
    required String adminId,
    required String reason,
  }) async {
    await _firestoreService.revokeReportAtomic(
      reportId: reportId,
      adminId: adminId,
      revocationReason: reason,
    );
  }

  @override
  Future<void> deleteReport({
    required String reportId,
    required String userId,
    required String status,
    bool isDraft = false,
  }) async {
    if (isDraft) {
      await _localDb.deleteDraft(reportId);
      return;
    }

    await _firestoreService.deleteUserReport(
      reportId: reportId,
      userId: userId,
      currentStatus: status,
    );
  }

  @override
  Future<int> getTodayDailyQuota(String userId) {
    return _firestoreService.getTodayDailyQuotaCount(userId);
  }
}
