import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/core/services/local_database_service.dart';
import 'package:seaward/core/utils/bbox_validator.dart';
import 'package:seaward/core/utils/grid_calculator.dart';
import 'package:seaward/core/utils/validators.dart';
import 'package:seaward/data/models/draft_report_model.dart';
import 'package:seaward/data/models/notification_model.dart';
import 'package:seaward/data/models/report_model.dart';
import 'package:seaward/data/services/cloudinary_service.dart';
import 'package:seaward/data/services/connectivity_service.dart';
import 'package:seaward/data/services/firestore_service.dart';

abstract class IReportRepository {
  Future<({String reportId, bool savedAsDraft})> submitReport({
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
    String? reporterUserId,
  });

  Future<void> revokeReport({
    required String reportId,
    required String adminId,
    required String reason,
    String? reporterUserId,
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

  /// Menyalin foto draf dari folder cache sementara ke direktori dokumen aplikasi
  /// agar tidak terhapus oleh sistem operasi sebelum sinkronisasi offline selesai.
  Future<List<String>> _persistDraftPhotoFiles(
    String reportId,
    List<File> photoFiles,
  ) async {
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final draftDir = Directory(p.join(docDir.path, 'seaward_draft_photos'));
      if (!draftDir.existsSync()) {
        await draftDir.create(recursive: true);
      }
      final savedPaths = <String>[];
      for (int i = 0; i < photoFiles.length; i++) {
        final src = photoFiles[i];
        final ext = p.extension(src.path).isNotEmpty ? p.extension(src.path) : '.jpg';
        final destPath = p.join(draftDir.path, '${reportId}_$i$ext');
        await src.copy(destPath);
        savedPaths.add(destPath);
      }
      return savedPaths;
    } catch (_) {
      return photoFiles.map((f) => f.path).toList();
    }
  }

  @override
  Future<({String reportId, bool savedAsDraft})> submitReport({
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

      final photoPaths = await _persistDraftPhotoFiles(reportId, photoFiles);
      await _localDb.saveDraft(draft, photoPaths);
      return (reportId: reportId, savedAsDraft: true);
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
          onProgress: (pVal) {
            final overall = (i + pVal) / totalPhotos;
            onUploadProgress?.call(overall);
          },
        );

        if (uploadRes.deleteToken != null) {
          uploadedTokens.add(uploadRes.deleteToken!);
        }

        reportPhotos.add(
          ReportPhotoModel(
            id: '${reportId}_photo_$i',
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

      return (reportId: reportId, savedAsDraft: false);
    } catch (e) {
      // Cleanup uploaded files via delete token if batch failed (NFR-20)
      for (final token in uploadedTokens) {
        try {
          await _cloudinaryService.deleteByToken(token);
        } catch (_) {}
      }

      // If online failed unexpectedly (jaringan/server), fallback save to draft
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
          final photoPaths = await _persistDraftPhotoFiles(reportId, photoFiles);
          await _localDb.saveDraft(draft, photoPaths);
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

    // Kirim notifikasi status verifikasi ke pelapor (FR-17)
    final reporterUid = originalReport.idPengguna;
    if (reporterUid != null && reporterUid.trim().isNotEmpty) {
      try {
        await _firestoreService.createNotification(
          NotificationModel(
            id: const Uuid().v4(),
            idPengguna: reporterUid,
            judul: 'Laporan Biota Terverifikasi!',
            pesan:
                'Laporan temuan ${correctedBiotaName ?? 'biota laut'} Anda telah diverifikasi oleh Admin dan dipublikasikan.',
            idLaporan: reportId,
            tipe: 'status_laporan',
            dibaca: false,
            waktu: DateTime.now(),
          ),
        );
      } catch (_) {}
    }
  }

  @override
  Future<void> rejectReport({
    required String reportId,
    required String adminId,
    required String reason,
    String? reporterUserId,
  }) async {
    await _firestoreService.rejectReport(
      reportId: reportId,
      adminId: adminId,
      rejectionReason: reason,
    );

    if (reporterUserId != null && reporterUserId.trim().isNotEmpty) {
      try {
        await _firestoreService.createNotification(
          NotificationModel(
            id: const Uuid().v4(),
            idPengguna: reporterUserId,
            judul: 'Laporan Biota Ditolak',
            pesan: 'Laporan Anda belum dapat diverifikasi. Alasan: $reason',
            idLaporan: reportId,
            tipe: 'status_laporan',
            dibaca: false,
            waktu: DateTime.now(),
          ),
        );
      } catch (_) {}
    }
  }

  @override
  Future<void> revokeReport({
    required String reportId,
    required String adminId,
    required String reason,
    String? reporterUserId,
  }) async {
    await _firestoreService.revokeReportAtomic(
      reportId: reportId,
      adminId: adminId,
      revocationReason: reason,
    );

    if (reporterUserId != null && reporterUserId.trim().isNotEmpty) {
      try {
        await _firestoreService.createNotification(
          NotificationModel(
            id: const Uuid().v4(),
            idPengguna: reporterUserId,
            judul: 'Verifikasi Laporan Dicabut',
            pesan: 'Status verifikasi laporan Anda dicabut oleh Admin. Alasan: $reason',
            idLaporan: reportId,
            tipe: 'status_laporan',
            dibaca: false,
            waktu: DateTime.now(),
          ),
        );
      } catch (_) {}
    }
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
