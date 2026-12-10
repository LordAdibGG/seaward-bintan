import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/data/models/report_model.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/data/repositories/biota_repository.dart';
import 'package:seaward/data/repositories/report_repository.dart';
import 'package:seaward/data/services/firestore_service.dart';

class AdminState {
  final bool isLoading;
  final String? errorMessage;
  final bool isSuccess;

  const AdminState({
    this.isLoading = false,
    this.errorMessage,
    this.isSuccess = false,
  });

  AdminState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool? isSuccess,
  }) {
    return AdminState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

class AdminViewModel extends StateNotifier<AdminState> {
  final IReportRepository _reportRepository;
  final IBiotaRepository _biotaRepository;
  final IFirestoreService _firestoreService;

  AdminViewModel({
    required IReportRepository reportRepository,
    required IBiotaRepository biotaRepository,
    required IFirestoreService firestoreService,
  })  : _reportRepository = reportRepository,
        _biotaRepository = biotaRepository,
        _firestoreService = firestoreService,
        super(const AdminState());

  /// Verifies a report atomically (FR-31)
  /// Requires BR-11 photo verification confirmation
  Future<void> verifyReport({
    required String reportId,
    required String adminId,
    required ReportModel report,
    required List<String> photoUrls,
    String? correctedBiotaId,
    String? correctedBiotaName,
    required bool br11PhotoConfirmed,
  }) async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      await _reportRepository.verifyReport(
        reportId: reportId,
        adminId: adminId,
        originalReport: report,
        photoUrls: photoUrls,
        correctedBiotaId: correctedBiotaId,
        correctedBiotaName: correctedBiotaName,
        br11PhotoConfirmed: br11PhotoConfirmed,
      );
      if (!mounted) return;
      state = state.copyWith(isLoading: false, isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  /// Rejects a report with mandatory reason (BR-05)
  Future<void> rejectReport({
    required String reportId,
    required String adminId,
    required String reason,
    String? reporterUserId,
  }) async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      await _reportRepository.rejectReport(
        reportId: reportId,
        adminId: adminId,
        reason: reason,
        reporterUserId: reporterUserId,
      );
      if (!mounted) return;
      state = state.copyWith(isLoading: false, isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  /// Revokes a verified report with mandatory reason (FR-41, BR-16)
  Future<void> revokeReport({
    required String reportId,
    required String adminId,
    required String reason,
    String? reporterUserId,
  }) async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      await _reportRepository.revokeReport(
        reportId: reportId,
        adminId: adminId,
        reason: reason,
        reporterUserId: reporterUserId,
      );
      if (!mounted) return;
      state = state.copyWith(isLoading: false, isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  /// Admin upserts biota to catalog (FR-32, BR-08)
  Future<void> saveBiota(BiotaModel biota) async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      await _firestoreService.adminUpsertBiota(biota);
      await _biotaRepository.syncKatalog();
      if (!mounted) return;
      state = state.copyWith(isLoading: false, isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  /// Admin soft-deletes biota from catalog (FR-32)
  Future<void> deleteBiota(String id) async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      await _firestoreService.adminSoftDeleteBiota(id);
      await _biotaRepository.syncKatalog();
      if (!mounted) return;
      state = state.copyWith(isLoading: false, isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  /// Deactivates or activates a user account (FR-35)
  Future<void> setUserAccountStatus(String userId, String status) async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      await _firestoreService.setAccountStatus(userId, status);
      if (!mounted) return;
      state = state.copyWith(isLoading: false, isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }
}

final adminViewModelProvider =
    StateNotifierProvider.autoDispose<AdminViewModel, AdminState>((ref) {
  return AdminViewModel(
    reportRepository: ref.watch(reportRepositoryProvider),
    biotaRepository: ref.watch(biotaRepositoryProvider),
    firestoreService: ref.watch(firestoreServiceProvider),
  );
});

final allUsersStreamProvider = StreamProvider.autoDispose<List<UserModel>>((ref) {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getAllUsersStream();
});
