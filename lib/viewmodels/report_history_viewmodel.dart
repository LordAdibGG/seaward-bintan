import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/services/local_database_service.dart';
import 'package:seaward/data/models/report_model.dart';
import 'package:seaward/data/repositories/report_repository.dart';

class ReportHistoryItem {
  final String id;
  final String? namaBiota;
  final int jumlahIndividu;
  final String kondisi;
  final String status; // draf, kedaluwarsa, menunggu, terverifikasi, ditolak
  final String areaPerkiraan;
  final DateTime waktuPengamatan;
  final String? alasanPenolakan;
  final bool isDraft;
  final List<String> photoPathsOrUrls;

  const ReportHistoryItem({
    required this.id,
    this.namaBiota,
    required this.jumlahIndividu,
    required this.kondisi,
    required this.status,
    required this.areaPerkiraan,
    required this.waktuPengamatan,
    this.alasanPenolakan,
    required this.isDraft,
    this.photoPathsOrUrls = const [],
  });

  bool get canBeDeleted => status != AppConstants.statusVerified;
}

class ReportHistoryState {
  final bool isLoading;
  final List<ReportHistoryItem> items;
  final String? errorMessage;

  const ReportHistoryState({
    this.isLoading = false,
    this.items = const [],
    this.errorMessage,
  });

  ReportHistoryState copyWith({
    bool? isLoading,
    List<ReportHistoryItem>? items,
    String? errorMessage,
  }) {
    return ReportHistoryState(
      isLoading: isLoading ?? this.isLoading,
      items: items ?? this.items,
      errorMessage: errorMessage,
    );
  }
}

class ReportHistoryViewModel extends StateNotifier<ReportHistoryState> {
  final IReportRepository _reportRepository;
  final LocalDatabaseService _localDb;

  ReportHistoryViewModel({
    required IReportRepository reportRepository,
    required LocalDatabaseService localDb,
  })  : _reportRepository = reportRepository,
        _localDb = localDb,
        super(const ReportHistoryState());

  Future<void> loadUserReports(String userId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      // 1. Load SQLite drafts
      final drafts = await _localDb.getAllDrafts();
      final draftItems = drafts.map((d) {
        final status = d.isExpired
            ? 'kedaluwarsa'
            : (d.status == 'gagal' ? 'gagal' : 'draf');
        return ReportHistoryItem(
          id: d.id,
          namaBiota: d.namaLokalBiota ?? 'Biota Laut (Draf)',
          jumlahIndividu: d.jumlahIndividu,
          kondisi: d.kondisi,
          status: status,
          areaPerkiraan: d.areaPerkiraan,
          waktuPengamatan: d.waktuPengamatan,
          alasanPenolakan: d.errorMessage,
          isDraft: true,
          photoPathsOrUrls: d.photos.map((p) => p.localPath).toList(),
        );
      }).toList();

      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        items: draftItems,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<bool> deleteReport({
    required String reportId,
    required String userId,
    required String status,
    required bool isDraft,
  }) async {
    try {
      await _reportRepository.deleteReport(
        reportId: reportId,
        userId: userId,
        status: status,
        isDraft: isDraft,
      );

      if (!mounted) return true;
      final updated = state.items.where((item) => item.id != reportId).toList();
      state = state.copyWith(items: updated, errorMessage: null);
      return true;
    } catch (e) {
      if (mounted) {
        state = state.copyWith(
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        );
      }
      return false;
    }
  }
}

final reportHistoryViewModelProvider =
    StateNotifierProvider.autoDispose<ReportHistoryViewModel, ReportHistoryState>((ref) {
  return ReportHistoryViewModel(
    reportRepository: ref.watch(reportRepositoryProvider),
    localDb: ref.watch(localDbProvider),
  );
});

final userReportsStreamProvider =
    StreamProvider.family<List<ReportModel>, String>((ref, userId) {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getUserReportsStream(userId);
});
