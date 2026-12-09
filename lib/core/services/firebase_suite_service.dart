import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Model konfigurasi aplikasi yang disimpan gratis di Cloud Firestore / Default Lokal
/// (Tanpa Firebase Remote Config agar 100% bebas biaya di paket Spark)
class RemoteAppConfig {
  final String announcementBanner;
  final bool showAnnouncement;
  final int maxDailyReports;
  final String emergencyHotlineBksda;
  final String emergencyHotlineDkp;
  final String conservationTip;
  final DateTime lastSynced;
  final bool isFromRemote;

  const RemoteAppConfig({
    required this.announcementBanner,
    required this.showAnnouncement,
    required this.maxDailyReports,
    required this.emergencyHotlineBksda,
    required this.emergencyHotlineDkp,
    required this.conservationTip,
    required this.lastSynced,
    this.isFromRemote = false,
  });

  String get announcementText => showAnnouncement ? announcementBanner : '';
  int get maxReportsPerDay => maxDailyReports;
  bool get enableLiveWeather => true;

  factory RemoteAppConfig.defaults() {
    return RemoteAppConfig(
      announcementBanner:
          'Pantau kondisi perairan Bintan & laporkan perjumpaan satwa laut dilindungi untuk konservasi.',
      showAnnouncement: true,
      maxDailyReports: 10,
      emergencyHotlineBksda: '0771-7001555',
      emergencyHotlineDkp: '0771-4575043',
      conservationTip:
          'Hindari menyentuh karang atau mengganggu penyu dan duyung saat pengamatan di lapangan.',
      lastSynced: DateTime.now(),
      isFromRemote: false,
    );
  }
}

/// Layanan Terpadu Firebase Suite (100% Gratis — Paket Spark $0/bulan)
/// Mencakup Opsi B (FCM Cloud Messaging) & Opsi C (Firebase Analytics) + Firestore
class FirebaseSuiteService {
  FirebaseSuiteService._internal();
  static final FirebaseSuiteService instance = FirebaseSuiteService._internal();

  FirebaseAnalytics? _analytics;
  RemoteAppConfig _currentConfig = RemoteAppConfig.defaults();

  RemoteAppConfig get currentConfig => _currentConfig;

  FirebaseAnalyticsObserver? get analyticsObserver {
    try {
      final analytics = _analytics ?? FirebaseAnalytics.instance;
      return FirebaseAnalyticsObserver(analytics: analytics);
    } catch (_) {
      return null;
    }
  }

  /// Inisialisasi non-blocking untuk Firebase Analytics (Opsi C)
  Future<void> initialize() async {
    try {
      _analytics = FirebaseAnalytics.instance;
      await _analytics!.setAnalyticsCollectionEnabled(true);
      await _analytics!.logAppOpen();
    } catch (e) {
      debugPrint('FirebaseAnalytics init info: $e');
    }
  }

  /// Sinkronisasi pengumuman dari koleksi Firestore (100% Gratis di Spark)
  Future<RemoteAppConfig> refreshRemoteConfig() => forceRefreshRemoteConfig();

  Future<RemoteAppConfig> forceRefreshRemoteConfig() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('KonfigurasiAplikasi')
          .doc('utama')
          .get()
          .timeout(const Duration(seconds: 4));

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        final defaults = RemoteAppConfig.defaults();
        _currentConfig = RemoteAppConfig(
          announcementBanner:
              (data['announcement_banner'] as String?) ?? defaults.announcementBanner,
          showAnnouncement: (data['show_announcement'] as bool?) ?? true,
          maxDailyReports: (data['max_daily_reports'] as int?) ?? 10,
          emergencyHotlineBksda:
              (data['emergency_hotline_bksda'] as String?) ?? defaults.emergencyHotlineBksda,
          emergencyHotlineDkp:
              (data['emergency_hotline_dkp'] as String?) ?? defaults.emergencyHotlineDkp,
          conservationTip:
              (data['conservation_tip'] as String?) ?? defaults.conservationTip,
          lastSynced: DateTime.now(),
          isFromRemote: true,
        );
      }
    } catch (_) {
      // Tetap gunakan default lokal jika belum ada dokumen
    }
    return _currentConfig;
  }

  // ===================================================================
  // OPSI C: FIREBASE ANALYTICS EVENTS (100% Gratis Tanpa Batas di Spark)
  // ===================================================================

  Future<void> logViewBiota({
    required String biotaId,
    required String namaLokal,
    required String statusIucn,
  }) async {
    try {
      await _analytics?.logEvent(
        name: 'view_biota_detail',
        parameters: {
          'biota_id': biotaId,
          'nama_lokal': namaLokal,
          'status_iucn': statusIucn,
        },
      );
    } catch (_) {}
  }

  Future<void> logSubmitReport({
    required String biotaName,
    required String kondisi,
    int photoCount = 1,
    required bool isOfflineDraft,
  }) async {
    try {
      await _analytics?.logEvent(
        name: 'submit_biota_report',
        parameters: {
          'biota_name': biotaName,
          'kondisi': kondisi,
          'photo_count': photoCount,
          'mode': isOfflineDraft ? 'offline_draft' : 'online_live',
        },
      );
    } catch (_) {}
  }

  Future<void> logToggleFavorite({
    required String biotaId,
    required bool added,
  }) async {
    try {
      await _analytics?.logEvent(
        name: 'toggle_favorite_biota',
        parameters: {
          'biota_id': biotaId,
          'action': added ? 'added' : 'removed',
        },
      );
    } catch (_) {}
  }

  Future<void> logCompleteQuiz({
    required int level,
    required int score,
    required bool passed,
  }) async {
    try {
      await _analytics?.logEvent(
        name: 'complete_quiz_level',
        parameters: {
          'level_number': level,
          'score': score,
          'passed': passed ? 1 : 0,
        },
      );
    } catch (_) {}
  }

  Future<void> logSearchBiota(String query) async {
    if (query.trim().length < 2) return;
    try {
      await _analytics?.logSearch(searchTerm: query.trim());
    } catch (_) {}
  }

  Future<void> logErrorEvent(String source, String errorDetail) async {
    try {
      await _analytics?.logEvent(
        name: 'app_diagnostic_warning',
        parameters: {
          'source': source,
          'detail': errorDetail.length > 90
              ? errorDetail.substring(0, 90)
              : errorDetail,
        },
      );
    } catch (_) {}
  }
}
