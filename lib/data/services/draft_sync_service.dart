import 'dart:async';
import 'dart:io';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/core/services/local_database_service.dart';
import 'package:seaward/core/services/notification_service.dart';
import 'package:seaward/core/utils/grid_calculator.dart';
import 'package:seaward/data/models/draft_report_model.dart';
import 'package:seaward/data/models/report_model.dart';
import 'package:seaward/data/repositories/points_admin_repository.dart';
import 'package:seaward/data/services/auth_service.dart';
import 'package:seaward/data/services/cloudinary_service.dart';
import 'package:seaward/data/services/connectivity_service.dart';
import 'package:seaward/data/services/firestore_service.dart';

/// Service for syncing offline drafts to Firebase (FR-13, UC-06)
class DraftSyncService {
  final LocalDatabaseService _localDb;
  final IFirestoreService _firestoreService;
  final ICloudinaryService _cloudinaryService;
  final IConnectivityService _connectivityService;
  final IAuthService _authService;
  final PointsAdminRepository? _pointsRepository;

  bool _isSyncing = false;
  StreamSubscription? _connectivitySub;

  DraftSyncService({
    LocalDatabaseService? localDb,
    IFirestoreService? firestoreService,
    ICloudinaryService? cloudinaryService,
    IConnectivityService? connectivityService,
    IAuthService? authService,
    PointsAdminRepository? pointsRepository,
  })  : _localDb = localDb ?? LocalDatabaseService.instance,
        _firestoreService = firestoreService ?? FirestoreService(),
        _cloudinaryService = cloudinaryService ?? CloudinaryService(),
        _connectivityService = connectivityService ?? ConnectivityService(),
        _authService = authService ?? AuthService(),
        _pointsRepository = pointsRepository;

  void startListening() {
    _connectivitySub?.cancel();
    unawaited(_recoverStuckDraftsAndSync());
    _connectivitySub = _connectivityService.onConnectivityChanged.listen((isConnected) {
      if (isConnected && !_isSyncing) {
        syncPendingDrafts();
      }
    });
  }

  Future<void> _recoverStuckDraftsAndSync() async {
    try {
      final drafts = await _localDb.getAllDrafts();
      for (final d in drafts) {
        if (d.status == 'sedang_kirim') {
          await _localDb.updateDraftStatus(d.id, 'draf');
        }
      }
    } catch (_) {}
    await syncPendingDrafts();
  }

  void stopListening() {
    _connectivitySub?.cancel();
  }

  /// Synchronizes all eligible drafts stored in SQLite
  Future<void> syncPendingDrafts() async {
    if (_isSyncing) return;
    final isOnline = await _connectivityService.isConnected;
    if (!isOnline) return;

    final user = _authService.currentUser;
    if (user == null) return;

    _isSyncing = true;
    try {
      final drafts = await _localDb.getAllDrafts();

      for (final draft in drafts) {
        // 1. Check expiration rule (FR-13d: > 30 days old)
        if (draft.isExpired) {
          await _localDb.updateDraftStatus(
            draft.id,
            'kedaluwarsa',
            errorMessage: 'Draf telah melewati 30 hari sejak waktu pengamatan (kedaluwarsa).',
          );
          continue;
        }

        // Only sync 'draf' or 'gagal'
        if (draft.status != 'draf' && draft.status != 'gagal') {
          continue;
        }

        await _syncSingleDraft(draft, user.uid);
      }
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _syncSingleDraft(DraftReportModel draft, String userId) async {
    await _localDb.updateDraftStatus(draft.id, 'sedang_kirim');
    final uploadedTokens = <String>[];
    final reportPhotos = <ReportPhotoModel>[];

    try {
      // 1. Upload photos to Cloudinary
      for (int i = 0; i < draft.photos.length; i++) {
        final photo = draft.photos[i];
        final photoFile = File(photo.localPath);

        if (!photoFile.existsSync()) {
          throw Exception('Berkas foto ${photo.localPath} tidak ditemukan di penyimpanan lokal.');
        }

        final uploadRes = await _cloudinaryService.uploadPhoto(imageFile: photoFile);
        if (uploadRes.deleteToken != null) {
          uploadedTokens.add(uploadRes.deleteToken!);
        }

        reportPhotos.add(
          ReportPhotoModel(
            id: '${draft.id}_photo_$i',
            idLaporan: draft.id,
            urlFoto: uploadRes.secureUrl,
            idBerkas: uploadRes.publicId,
            urutan: i,
          ),
        );
      }

      // 2. Submit to Firestore in atomic batch (NFR-18)
      final kisiLat = GridCalculator.calculateKisiLintang(draft.latitude);
      final kisiLng = GridCalculator.calculateKisiBujur(draft.longitude);

      final reportModel = ReportModel(
        id: draft.id,
        idPengguna: userId,
        idBiota: draft.idBiota,
        jumlahIndividu: draft.jumlahIndividu,
        kondisi: draft.kondisi,
        catatan: draft.catatan,
        kisiLintang: kisiLat,
        kisiBujur: kisiLng,
        waktuPengamatan: draft.waktuPengamatan,
        waktuLapor: DateTime.now(),
        statusVerifikasi: AppConstants.statusPending,
      );

      final exactLocation = ExactLocationModel(
        idLaporan: draft.id,
        latitude: draft.latitude,
        longitude: draft.longitude,
      );

      await _firestoreService.submitReportAtomic(
        report: reportModel,
        exactLocation: exactLocation,
        photos: reportPhotos,
      );

      // 3. Delete draft from SQLite upon success
      await _localDb.deleteDraft(draft.id);

      // 4. Klaim poin laporan (+10 poin) secara idempoten dengan reportId deterministik
      try {
        await _pointsRepository?.claimActivityPoints(
          type: 'report_submit',
          amount: 10,
          reason: 'Mengirim Laporan Temuan Biota Laut',
          referenceId: 'rpt_submit_${draft.id}',
        );
      } catch (_) {}

      // 5. Notify user locally
      NotificationService.instance.showLocalNotification(
        id: draft.id.hashCode,
        title: 'Laporan Berhasil Terkirim',
        body: 'Draf laporan untuk biota ${draft.namaLokalBiota ?? "Liar"} telah berhasil disinkronkan ke server.',
        payload: '/report-detail/${draft.id}',
      );
    } on DailyQuotaExceededException {
      // Keep draft in SQLite, will retry after midnight WIB (BR-07, FR-13c)
      await _localDb.updateDraftStatus(
        draft.id,
        'draf',
        errorMessage: 'Batas kuota harian tercapai. Draf akan otomatis dicoba kirim setelah 00:00 WIB.',
      );
    } catch (e) {
      // Clean up uploaded photos via delete token if batch failed (NFR-20)
      for (final token in uploadedTokens) {
        try {
          await _cloudinaryService.deleteByToken(token);
        } catch (_) {}
      }

      await _localDb.updateDraftStatus(
        draft.id,
        'gagal',
        errorMessage: 'Gagal mengirim laporan: $e',
        retryCount: draft.retryCount + 1,
      );
    }
  }
}
