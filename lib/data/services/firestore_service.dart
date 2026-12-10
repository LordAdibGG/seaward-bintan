import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/core/utils/wib_date_utils.dart';
import 'package:seaward/data/models/article_model.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/data/models/contact_model.dart';
import 'package:seaward/data/models/notification_model.dart';
import 'package:seaward/data/models/quiz_model.dart';
import 'package:seaward/data/models/report_model.dart';
import 'package:seaward/data/models/user_model.dart';

abstract class IFirestoreService {
  // Biota
  Stream<List<BiotaModel>> getPublicBiotaStream();
  Future<List<BiotaModel>> getIncrementalBiotaUpdates(int lastSyncMillis);
  Future<BiotaModel?> getBiotaById(String id);
  Future<void> adminUpsertBiota(BiotaModel biota);
  Future<void> adminSoftDeleteBiota(String id);

  // Reports
  Future<void> submitReportAtomic({
    required ReportModel report,
    required ExactLocationModel exactLocation,
    required List<ReportPhotoModel> photos,
  });
  Stream<List<ReportModel>> getUserReportsStream(String userId);
  Stream<List<PublicReportModel>> getPublicReportsStream();
  Stream<List<ReportModel>> getAdminReportsStream({String? statusFilter});
  Future<ExactLocationModel?> getExactLocation(String reportId);
  Future<List<ReportPhotoModel>> getReportPhotos(String reportId);
  Future<void> verifyReportAtomic({
    required String reportId,
    required String adminId,
    required PublicReportModel publicReport,
    String? correctedBiotaId,
  });
  Future<void> rejectReport({
    required String reportId,
    required String adminId,
    required String rejectionReason,
  });
  Future<void> revokeReportAtomic({
    required String reportId,
    required String adminId,
    required String revocationReason,
  });
  Future<void> deleteUserReport({
    required String reportId,
    required String userId,
    required String currentStatus,
  });
  Future<int> getTodayDailyQuotaCount(String userId);

  // Articles & Quizzes
  Future<void> createArticle(ArticleModel article);
  Stream<List<ArticleModel>> getArticlesStream({String? category});
  Stream<List<QuizModel>> getQuizzesStream();
  Future<List<QuizQuestionModel>> getQuizQuestions(String quizId);
  Future<void> adminUpsertQuiz(QuizModel quiz);
  Future<void> adminUpsertQuestion(QuizQuestionModel question);
  Future<void> seedQuizzesBatch(List<QuizModel> quizzes);
  Future<List<QuizModel>> getAllQuizzesFromFirestore();
  Future<void> saveQuizResult(QuizResultModel result);
  Stream<List<QuizResultModel>> getUserQuizHistoryStream(String userId);
  Future<void> saveLevelProgress(QuizLevelProgressModel progress);
  Stream<List<QuizLevelProgressModel>> getUserLevelProgressStream(String userId);
  Future<void> saveQuizBadge(String userId, QuizBadgeModel badge);
  Stream<List<QuizBadgeModel>> getUserBadgesStream(String userId);

  // Contacts & Notifications
  Stream<List<ContactModel>> getContactsStream();
  Stream<List<NotificationModel>> getUserNotificationsStream(String userId);
  Future<void> markNotificationAsRead(String notificationId);
  Future<int> markAllNotificationsAsRead(String userId);
  Future<void> createNotification(NotificationModel notification);

  // Favorites
  Future<void> toggleFavoriteBiota(String userId, String biotaId);
  Future<bool> isBiotaFavorite(String userId, String biotaId);
  Stream<List<String>> getUserFavoritesStream(String userId);

  // Admin user management
  Stream<List<UserModel>> getAllUsersStream();
  Future<void> setAccountStatus(String userId, String status);

  // Account deletion & Anonymization (FR-39, BR-14)
  Future<void> anonymizeAndCleanUserData(String userId);
}

class FirestoreService implements IFirestoreService {
  final FirebaseFirestore _firestore;

  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // ==========================================
  // BIOTA CATALOG
  // ==========================================

  @override
  Stream<List<BiotaModel>> getPublicBiotaStream() {
    return _firestore
        .collection(AppConstants.biotaCollection)
        .where('status_publikasi', isEqualTo: 'terbit')
        .where('dihapus', isEqualTo: false)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => BiotaModel.fromFirestore(doc)).toList());
  }

  @override
  Future<List<BiotaModel>> getIncrementalBiotaUpdates(int lastSyncMillis) async {
    final lastSyncDate = DateTime.fromMillisecondsSinceEpoch(lastSyncMillis);
    final snapshot = await _firestore
        .collection(AppConstants.biotaCollection)
        .where('status_publikasi', isEqualTo: 'terbit')
        .where('dihapus', isEqualTo: false)
        .where('waktu_diubah', isGreaterThan: Timestamp.fromDate(lastSyncDate))
        .get();

    return snapshot.docs.map((doc) => BiotaModel.fromFirestore(doc)).toList();
  }

  @override
  Future<BiotaModel?> getBiotaById(String id) async {
    final doc = await _firestore.collection(AppConstants.biotaCollection).doc(id).get();
    if (!doc.exists) return null;
    return BiotaModel.fromFirestore(doc);
  }

  @override
  Future<void> adminUpsertBiota(BiotaModel biota) async {
    // BR-08: Entri katalog tanpa sumber rujukan tidak boleh berstatus terbit
    if (biota.statusPublikasi == 'terbit' && biota.sumberRujukan.trim().isEmpty) {
      throw const ValidationException(
        'Biota dengan status "terbit" wajib mencantumkan sumber rujukan ilmiah.',
      );
    }

    final docRef = biota.id.isEmpty
        ? _firestore.collection(AppConstants.biotaCollection).doc()
        : _firestore.collection(AppConstants.biotaCollection).doc(biota.id);

    await docRef.set(biota.toFirestore(), SetOptions(merge: true));
  }

  @override
  Future<void> adminSoftDeleteBiota(String id) async {
    await _firestore.collection(AppConstants.biotaCollection).doc(id).update({
      'dihapus': true,
      'waktu_diubah': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // REPORTS & ATOMIC BATCH SUBMISSION (NFR-18, BR-07, BR-04)
  // ==========================================

  @override
  Future<int> getTodayDailyQuotaCount(String userId) async {
    final docId = WibDateUtils.getDailyQuotaDocId(userId, DateTime.now());
    final doc = await _firestore
        .collection(AppConstants.dailyQuotaCollection)
        .doc(docId)
        .get();

    if (!doc.exists) return 0;
    return (doc.data()?['jumlah'] as int?) ?? 0;
  }

  @override
  Future<void> submitReportAtomic({
    required ReportModel report,
    required ExactLocationModel exactLocation,
    required List<ReportPhotoModel> photos,
  }) async {
    final userId = report.idPengguna;
    if (userId == null) {
      throw const AuthException('Pengguna wajib login untuk mengirim laporan.');
    }

    // 1. Check daily quota (BR-07, FR-40)
    final quotaDocId = WibDateUtils.getDailyQuotaDocId(userId, DateTime.now());
    final quotaRef = _firestore
        .collection(AppConstants.dailyQuotaCollection)
        .doc(quotaDocId);

    final quotaSnapshot = await quotaRef.get();
    final currentQuota = quotaSnapshot.exists
        ? (quotaSnapshot.data()?['jumlah'] as int? ?? 0)
        : 0;

    if (currentQuota >= AppConstants.maxReportsPerDay) {
      throw const DailyQuotaExceededException();
    }

    // 2. Perform Atomic Write Batch (NFR-18: max 6 writes)
    final batch = _firestore.batch();

    // a. Write LaporanBiota
    final reportRef = _firestore
        .collection(AppConstants.reportsCollection)
        .doc(report.id);
    batch.set(reportRef, report.toFirestore());

    // b. Write LokasiTepat (Separate document for privacy NFR-14)
    final locationRef = _firestore
        .collection(AppConstants.exactLocationsCollection)
        .doc(report.id);
    batch.set(locationRef, exactLocation.toFirestore());

    // c. Write FotoLaporan (1 to 3 items)
    for (final photo in photos) {
      final photoRef = _firestore
          .collection(AppConstants.reportPhotosCollection)
          .doc(photo.id);
      batch.set(photoRef, photo.toFirestore());
    }

    // d. Increment DailyQuota (BR-07)
    final todayWibStr = WibDateUtils.formatWibDateString(DateTime.now());
    batch.set(
      quotaRef,
      {
        'id_pengguna': userId,
        'tanggal': todayWibStr,
        'jumlah': FieldValue.increment(1),
      },
      SetOptions(merge: true),
    );

    // Commit atomic batch
    await batch.commit();
  }

  @override
  Stream<List<ReportModel>> getUserReportsStream(String userId) {
    return _firestore
        .collection(AppConstants.reportsCollection)
        .where('id_pengguna', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((doc) => ReportModel.fromFirestore(doc)).toList();
      list.sort((a, b) => b.waktuPengamatan.compareTo(a.waktuPengamatan));
      return list;
    });
  }

  @override
  Stream<List<PublicReportModel>> getPublicReportsStream() {
    return _firestore
        .collection(AppConstants.publicReportsCollection)
        .orderBy('waktu_pengamatan', descending: true)
        .limit(40)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PublicReportModel.fromFirestore(doc))
            .toList());
  }

  @override
  Stream<List<ReportModel>> getAdminReportsStream({String? statusFilter}) {
    Query query = _firestore.collection(AppConstants.reportsCollection);
    if (statusFilter != null && statusFilter.isNotEmpty && statusFilter != 'semua') {
      query = query.where('status_verifikasi', isEqualTo: statusFilter);
    }
    return query
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((doc) => ReportModel.fromFirestore(doc)).toList();
      list.sort((a, b) => b.waktuPengamatan.compareTo(a.waktuPengamatan));
      return list;
    });
  }

  @override
  Future<ExactLocationModel?> getExactLocation(String reportId) async {
    final doc = await _firestore
        .collection(AppConstants.exactLocationsCollection)
        .doc(reportId)
        .get();
    if (!doc.exists) return null;
    return ExactLocationModel.fromFirestore(doc);
  }

  @override
  Future<List<ReportPhotoModel>> getReportPhotos(String reportId) async {
    final snapshot = await _firestore
        .collection(AppConstants.reportPhotosCollection)
        .where('id_laporan', isEqualTo: reportId)
        .get();

    final photos = snapshot.docs
        .map((doc) => ReportPhotoModel.fromFirestore(doc))
        .toList();
    photos.sort((a, b) => a.urutan.compareTo(b.urutan));
    return photos;
  }

  @override
  Future<void> verifyReportAtomic({
    required String reportId,
    required String adminId,
    required PublicReportModel publicReport,
    String? correctedBiotaId,
  }) async {
    final batch = _firestore.batch();

    // 1. Update LaporanBiota status
    final reportRef = _firestore
        .collection(AppConstants.reportsCollection)
        .doc(reportId);

    final updateData = <String, dynamic>{
      'status_verifikasi': AppConstants.statusVerified,
      'id_verifikator': adminId,
      'waktu_verifikasi': FieldValue.serverTimestamp(),
    };
    if (correctedBiotaId != null) {
      updateData['id_biota'] = correctedBiotaId;
    }
    batch.update(reportRef, updateData);

    // 2. Create LaporanPublik document (FR-31)
    final publicRef = _firestore
        .collection(AppConstants.publicReportsCollection)
        .doc(reportId);
    batch.set(publicRef, publicReport.toFirestore());

    await batch.commit();
  }

  @override
  Future<void> rejectReport({
    required String reportId,
    required String adminId,
    required String rejectionReason,
  }) async {
    if (rejectionReason.trim().length < AppConstants.minRejectionReasonLength) {
      throw const ValidationException(
        'Alasan penolakan laporan wajib diisi minimal 10 karakter.',
      );
    }

    await _firestore
        .collection(AppConstants.reportsCollection)
        .doc(reportId)
        .update({
      'status_verifikasi': AppConstants.statusRejected,
      'alasan_penolakan': rejectionReason.trim(),
      'id_verifikator': adminId,
      'waktu_verifikasi': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> revokeReportAtomic({
    required String reportId,
    required String adminId,
    required String revocationReason,
  }) async {
    if (revocationReason.trim().length < AppConstants.minRejectionReasonLength) {
      throw const ValidationException(
        'Alasan penarikan laporan terverifikasi wajib diisi minimal 10 karakter.',
      );
    }

    final batch = _firestore.batch();

    // 1. Update status to rejected with reason
    final reportRef = _firestore
        .collection(AppConstants.reportsCollection)
        .doc(reportId);
    batch.update(reportRef, {
      'status_verifikasi': AppConstants.statusRejected,
      'alasan_penolakan': revocationReason.trim(),
      'id_verifikator': adminId,
      'waktu_verifikasi': FieldValue.serverTimestamp(),
    });

    // 2. Delete LaporanPublik document (FR-41)
    final publicRef = _firestore
        .collection(AppConstants.publicReportsCollection)
        .doc(reportId);
    batch.delete(publicRef);

    await batch.commit();
  }

  @override
  Future<void> deleteUserReport({
    required String reportId,
    required String userId,
    required String currentStatus,
  }) async {
    // BR-10: Laporan terverifikasi TIDAK dapat dihapus oleh pelapor
    if (currentStatus == AppConstants.statusVerified) {
      throw const ValidationException(
        'Laporan yang telah terverifikasi tidak dapat dihapus oleh pengguna untuk menjaga keutuhan data pemantauan.',
      );
    }

    // Delete LaporanBiota, LokasiTepat, and FotoLaporan
    final batch = _firestore.batch();
    batch.delete(_firestore.collection(AppConstants.reportsCollection).doc(reportId));
    batch.delete(_firestore.collection(AppConstants.exactLocationsCollection).doc(reportId));

    // Get photos
    final photos = await _firestore
        .collection(AppConstants.reportPhotosCollection)
        .where('id_laporan', isEqualTo: reportId)
        .get();

    for (final doc in photos.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  // ==========================================
  // ARTICLES & QUIZZES
  // ==========================================

  @override
  Future<void> createArticle(ArticleModel article) async {
    await _firestore
        .collection(AppConstants.articlesCollection)
        .doc(article.id)
        .set(article.toFirestore(), SetOptions(merge: true));
  }

  @override
  Stream<List<ArticleModel>> getArticlesStream({String? category}) {
    Query query = _firestore.collection(AppConstants.articlesCollection);
    if (category != null && category.isNotEmpty && category != 'semua') {
      query = query.where('kategori', isEqualTo: category);
    }
    return query.snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => ArticleModel.fromFirestore(doc)).toList());
  }

  @override
  Stream<List<QuizModel>> getQuizzesStream() {
    return _firestore.collection(AppConstants.quizzesCollection).snapshots().map(
          (snapshot) =>
              snapshot.docs.map((doc) => QuizModel.fromFirestore(doc)).toList(),
        );
  }

  @override
  Future<void> adminUpsertQuiz(QuizModel quiz) async {
    await _firestore
        .collection(AppConstants.quizzesCollection)
        .doc(quiz.id)
        .set(quiz.toFirestore(), SetOptions(merge: true));
  }

  @override
  Future<void> adminUpsertQuestion(QuizQuestionModel question) async {
    await _firestore
        .collection(AppConstants.quizQuestionsCollection)
        .doc(question.id)
        .set(question.toFirestore(), SetOptions(merge: true));
  }

  @override
  Future<void> seedQuizzesBatch(List<QuizModel> quizzes) async {
    final batch = _firestore.batch();
    for (final quiz in quizzes) {
      final quizRef =
          _firestore.collection(AppConstants.quizzesCollection).doc(quiz.id);
      batch.set(quizRef, quiz.toFirestore(), SetOptions(merge: true));

      for (final question in quiz.soal) {
        final qRef = _firestore
            .collection(AppConstants.quizQuestionsCollection)
            .doc(question.id);
        batch.set(qRef, question.toFirestore(), SetOptions(merge: true));
      }
    }
    await batch.commit();
  }

  @override
  Future<List<QuizModel>> getAllQuizzesFromFirestore() async {
    final snapshot = await _firestore
        .collection(AppConstants.quizzesCollection)
        .orderBy('level')
        .get();

    return snapshot.docs
        .map((doc) => QuizModel.fromFirestore(doc))
        .toList();
  }

  @override
  Future<List<QuizQuestionModel>> getQuizQuestions(String quizId) async {
    final snapshot = await _firestore
        .collection(AppConstants.quizQuestionsCollection)
        .where('id_kuis', isEqualTo: quizId)
        .get();

    return snapshot.docs
        .map((doc) => QuizQuestionModel.fromFirestore(doc))
        .toList();
  }

  @override
  Future<void> saveQuizResult(QuizResultModel result) async {
    await _firestore
        .collection(AppConstants.quizHistoryCollection)
        .doc(result.id)
        .set(result.toFirestore());
  }

  @override
  Stream<List<QuizResultModel>> getUserQuizHistoryStream(String userId) {
    return _firestore
        .collection(AppConstants.quizHistoryCollection)
        .where('id_pengguna', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => QuizResultModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) => b.waktuSelesai.compareTo(a.waktuSelesai));
      return list;
    });
  }

  @override
  Future<void> saveLevelProgress(QuizLevelProgressModel progress) async {
    final docId = '${progress.userId}_lvl_${progress.level}';
    await _firestore
        .collection(AppConstants.quizProgressCollection)
        .doc(docId)
        .set(progress.toFirestore(), SetOptions(merge: true));
  }

  @override
  Stream<List<QuizLevelProgressModel>> getUserLevelProgressStream(String userId) {
    return _firestore
        .collection(AppConstants.quizProgressCollection)
        .where('id_pengguna', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => QuizLevelProgressModel.fromFirestore(doc))
            .toList());
  }

  @override
  Future<void> saveQuizBadge(String userId, QuizBadgeModel badge) async {
    final docId = '${userId}_badge_${badge.level}';
    await _firestore
        .collection(AppConstants.quizBadgesCollection)
        .doc(docId)
        .set(badge.toFirestore(userId), SetOptions(merge: true));
  }

  @override
  Stream<List<QuizBadgeModel>> getUserBadgesStream(String userId) {
    return _firestore
        .collection(AppConstants.quizBadgesCollection)
        .where('id_pengguna', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => QuizBadgeModel.fromFirestore(doc))
            .toList());
  }

  // ==========================================
  // CONTACTS & NOTIFICATIONS
  // ==========================================

  @override
  Stream<List<ContactModel>> getContactsStream() {
    return _firestore
        .collection(AppConstants.contactsCollection)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => ContactModel.fromFirestore(doc)).toList());
  }

  @override
  Stream<List<NotificationModel>> getUserNotificationsStream(String userId) {
    return _firestore
        .collection(AppConstants.notificationsCollection)
        .where('id_pengguna', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => NotificationModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) => b.waktu.compareTo(a.waktu));
      return list;
    });
  }

  @override
  Future<void> markNotificationAsRead(String notificationId) async {
    await _firestore
        .collection(AppConstants.notificationsCollection)
        .doc(notificationId)
        .update({'dibaca': true});
  }

  @override
  Future<int> markAllNotificationsAsRead(String userId) async {
    final trimmedUserId = userId.trim();
    if (trimmedUserId.isEmpty) return 0;

    final unreadSnapshot = await _firestore
        .collection(AppConstants.notificationsCollection)
        .where('id_pengguna', isEqualTo: trimmedUserId)
        .where('dibaca', isEqualTo: false)
        .get();

    if (unreadSnapshot.docs.isEmpty) return 0;

    // Gunakan operasi WriteBatch atomik (maksimal 500 dokumen per batch Firestore)
    const int batchChunkLimit = 450;
    final docs = unreadSnapshot.docs;
    for (int i = 0; i < docs.length; i += batchChunkLimit) {
      final batch = _firestore.batch();
      final end = (i + batchChunkLimit < docs.length)
          ? i + batchChunkLimit
          : docs.length;
      for (int j = i; j < end; j++) {
        batch.update(docs[j].reference, {'dibaca': true});
      }
      await batch.commit();
    }

    return docs.length;
  }

  @override
  Future<void> createNotification(NotificationModel notification) async {
    await _firestore
        .collection(AppConstants.notificationsCollection)
        .doc(notification.id)
        .set(notification.toFirestore());
  }

  // ==========================================
  // FAVORITES
  // ==========================================

  @override
  Future<void> toggleFavoriteBiota(String userId, String biotaId) async {
    final docId = '${userId}_$biotaId';
    final ref = _firestore.collection(AppConstants.favoritesCollection).doc(docId);
    final doc = await ref.get();
    if (doc.exists) {
      await ref.delete();
    } else {
      await ref.set({
        'id_pengguna': userId,
        'id_biota': biotaId,
        'waktu': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Future<bool> isBiotaFavorite(String userId, String biotaId) async {
    final docId = '${userId}_$biotaId';
    final doc = await _firestore
        .collection(AppConstants.favoritesCollection)
        .doc(docId)
        .get();
    return doc.exists;
  }

  @override
  Stream<List<String>> getUserFavoritesStream(String userId) {
    return _firestore
        .collection(AppConstants.favoritesCollection)
        .where('id_pengguna', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => doc.data()['id_biota'] as String)
            .toList());
  }

  // ==========================================
  // ADMIN USER MANAGEMENT (FR-35)
  // ==========================================

  @override
  Stream<List<UserModel>> getAllUsersStream() {
    return _firestore
        .collection(AppConstants.usersCollection)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList());
  }

  @override
  Future<void> setAccountStatus(String userId, String status) async {
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .update({'status_akun': status});
  }

  // ==========================================
  // ACCOUNT DELETION & ANONYMIZATION (FR-39, BR-14)
  // ==========================================

  @override
  Future<void> anonymizeAndCleanUserData(String userId) async {
    final ops = <void Function(WriteBatch)>[];

    // 1. Anonymize verified reports & delete unverified/rejected reports (BR-14)
    final allUserReports = await _firestore
        .collection(AppConstants.reportsCollection)
        .where('id_pengguna', isEqualTo: userId)
        .get();

    for (final doc in allUserReports.docs) {
      if (doc.data()['status_verifikasi'] == AppConstants.statusVerified) {
        ops.add((b) => b.update(doc.reference, {'id_pengguna': null}));
      } else {
        final reportId = doc.id;
        ops.add((b) => b.delete(doc.reference));
        ops.add((b) => b.delete(
              _firestore
                  .collection(AppConstants.exactLocationsCollection)
                  .doc(reportId),
            ));

        final photos = await _firestore
            .collection(AppConstants.reportPhotosCollection)
            .where('id_laporan', isEqualTo: reportId)
            .get();
        for (final p in photos.docs) {
          ops.add((b) => b.delete(p.reference));
        }
      }
    }

    // 2. Delete favorites, quiz history, quiz progress, quiz badges, & notifications
    final collectionsToPurge = <String>[
      AppConstants.favoritesCollection,
      AppConstants.quizHistoryCollection,
      AppConstants.quizProgressCollection,
      AppConstants.quizBadgesCollection,
      AppConstants.notificationsCollection,
    ];

    for (final col in collectionsToPurge) {
      final snap = await _firestore
          .collection(col)
          .where('id_pengguna', isEqualTo: userId)
          .get();
      for (final d in snap.docs) {
        ops.add((b) => b.delete(d.reference));
      }
    }

    // 3. Delete User document (terakhir agar aturan isUser/isAccountActive tetap lolos pada chunk sebelumnya)
    ops.add((b) => b.delete(
          _firestore.collection(AppConstants.usersCollection).doc(userId),
        ));

    // Commit secara bertahap (maks 450 op/batch) agar aman dari batas 500 operasi Firestore
    const int chunkSize = 450;
    for (int i = 0; i < ops.length; i += chunkSize) {
      final batch = _firestore.batch();
      final end = (i + chunkSize < ops.length) ? i + chunkSize : ops.length;
      for (int j = i; j < end; j++) {
        ops[j](batch);
      }
      await batch.commit();
    }
  }
}
