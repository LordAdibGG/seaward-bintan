import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/data/models/point_and_withdrawal_models.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/data/repositories/points_admin_repository.dart';

String formatCleanError(Object e) {
  if (e is AppException) return e.message;
  return e.toString().replaceFirst('Exception: ', '');
}

// ==========================================================
// PROVIDERS RINGKASAN & PENGATURAN ADMIN
// ==========================================================

final adminStatsProvider =
    FutureProvider.autoDispose<AdminStatsModel>((ref) async {
  final repo = ref.watch(pointsAdminRepositoryProvider);
  return repo.getAdminStats();
});

final adminPayoutSettingsProvider =
    FutureProvider.autoDispose<PayoutSettingsModel>((ref) async {
  final repo = ref.watch(pointsAdminRepositoryProvider);
  return repo.getAdminSettings();
});

// ==========================================================
// VIEWMODEL DAFTAR USER ADMIN (SEARCH, FILTER, PAGINATION)
// ==========================================================

class AdminUsersState {
  final bool isLoading;
  final List<UserModel> users;
  final PaginationMeta pagination;
  final String search;
  final String roleFilter; // all, user, admin
  final String statusFilter; // all, aktif, nonaktif
  final String? errorMessage;

  const AdminUsersState({
    this.isLoading = false,
    this.users = const [],
    this.pagination = const PaginationMeta(),
    this.search = '',
    this.roleFilter = 'all',
    this.statusFilter = 'all',
    this.errorMessage,
  });

  AdminUsersState copyWith({
    bool? isLoading,
    List<UserModel>? users,
    PaginationMeta? pagination,
    String? search,
    String? roleFilter,
    String? statusFilter,
    String? errorMessage,
  }) {
    return AdminUsersState(
      isLoading: isLoading ?? this.isLoading,
      users: users ?? this.users,
      pagination: pagination ?? this.pagination,
      search: search ?? this.search,
      roleFilter: roleFilter ?? this.roleFilter,
      statusFilter: statusFilter ?? this.statusFilter,
      errorMessage: errorMessage,
    );
  }
}

class AdminUsersNotifier extends StateNotifier<AdminUsersState> {
  final PointsAdminRepository _repo;

  AdminUsersNotifier(this._repo) : super(const AdminUsersState()) {
    loadUsers(page: 1);
  }

  Future<void> loadUsers({
    int? page,
    String? search,
    String? roleFilter,
    String? statusFilter,
  }) async {
    final nextSearch = search ?? state.search;
    final nextRole = roleFilter ?? state.roleFilter;
    final nextStatus = statusFilter ?? state.statusFilter;
    final nextPage = page ?? state.pagination.page;

    state = state.copyWith(
      isLoading: true,
      search: nextSearch,
      roleFilter: nextRole,
      statusFilter: nextStatus,
      errorMessage: null,
    );

    try {
      final res = await _repo.getAdminUsers(
        search: nextSearch,
        role: nextRole,
        status: nextStatus,
        page: nextPage,
        limit: 15,
      );
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        users: res.items,
        pagination: res.pagination,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: formatCleanError(e),
      );
    }
  }
}

final adminUsersNotifierProvider =
    StateNotifierProvider.autoDispose<AdminUsersNotifier, AdminUsersState>(
        (ref) {
  return AdminUsersNotifier(ref.watch(pointsAdminRepositoryProvider));
});

// ==========================================================
// VIEWMODEL KELOLA PENARIKAN ADMIN
// ==========================================================

class AdminWithdrawalsState {
  final bool isLoading;
  final bool isProcessingAction;
  final List<WithdrawalModel> items;
  final PaginationMeta pagination;
  final String statusFilter; // all, pending, approved, paid, rejected
  final String search;
  final String? errorMessage;

  const AdminWithdrawalsState({
    this.isLoading = false,
    this.isProcessingAction = false,
    this.items = const [],
    this.pagination = const PaginationMeta(),
    this.statusFilter = 'all',
    this.search = '',
    this.errorMessage,
  });

  AdminWithdrawalsState copyWith({
    bool? isLoading,
    bool? isProcessingAction,
    List<WithdrawalModel>? items,
    PaginationMeta? pagination,
    String? statusFilter,
    String? search,
    String? errorMessage,
  }) {
    return AdminWithdrawalsState(
      isLoading: isLoading ?? this.isLoading,
      isProcessingAction: isProcessingAction ?? this.isProcessingAction,
      items: items ?? this.items,
      pagination: pagination ?? this.pagination,
      statusFilter: statusFilter ?? this.statusFilter,
      search: search ?? this.search,
      errorMessage: errorMessage,
    );
  }
}

class AdminWithdrawalsNotifier extends StateNotifier<AdminWithdrawalsState> {
  final PointsAdminRepository _repo;

  AdminWithdrawalsNotifier(this._repo)
      : super(const AdminWithdrawalsState()) {
    loadWithdrawals(page: 1);
  }

  Future<void> loadWithdrawals({
    int? page,
    String? statusFilter,
    String? search,
  }) async {
    final nextStatus = statusFilter ?? state.statusFilter;
    final nextSearch = search ?? state.search;
    final nextPage = page ?? state.pagination.page;

    state = state.copyWith(
      isLoading: true,
      statusFilter: nextStatus,
      search: nextSearch,
      errorMessage: null,
    );

    try {
      final res = await _repo.getAdminWithdrawals(
        status: nextStatus,
        search: nextSearch,
        page: nextPage,
        limit: 15,
      );
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        items: res.items,
        pagination: res.pagination,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: formatCleanError(e),
      );
    }
  }

  Future<String?> approve(int withdrawalId) async {
    if (state.isProcessingAction) return 'Aksi lain sedang diproses.';
    state = state.copyWith(isProcessingAction: true, errorMessage: null);
    try {
      await _repo.approveWithdrawal(withdrawalId);
      if (!mounted) return null;
      await loadWithdrawals(page: state.pagination.page);
      if (mounted) state = state.copyWith(isProcessingAction: false);
      return null;
    } catch (e) {
      final msg = formatCleanError(e);
      if (mounted) state = state.copyWith(isProcessingAction: false);
      return msg;
    }
  }

  Future<String?> reject(int withdrawalId, String reason) async {
    if (state.isProcessingAction) return 'Aksi lain sedang diproses.';
    state = state.copyWith(isProcessingAction: true, errorMessage: null);
    try {
      await _repo.rejectWithdrawal(withdrawalId: withdrawalId, reason: reason);
      if (!mounted) return null;
      await loadWithdrawals(page: state.pagination.page);
      if (mounted) state = state.copyWith(isProcessingAction: false);
      return null;
    } catch (e) {
      final msg = formatCleanError(e);
      if (mounted) state = state.copyWith(isProcessingAction: false);
      return msg;
    }
  }

  Future<({WithdrawalModel? withdrawal, String? error})> markPaidWithResult(
    int withdrawalId,
    String paymentReference,
  ) async {
    if (state.isProcessingAction) {
      return (withdrawal: null, error: 'Aksi lain sedang diproses.');
    }
    state = state.copyWith(isProcessingAction: true, errorMessage: null);
    try {
      final updated = await _repo.markWithdrawalPaid(
        withdrawalId: withdrawalId,
        paymentReference: paymentReference,
      );
      if (!mounted) return (withdrawal: updated, error: null);
      await loadWithdrawals(page: state.pagination.page);
      if (mounted) state = state.copyWith(isProcessingAction: false);
      return (withdrawal: updated, error: null);
    } catch (e) {
      final msg = formatCleanError(e);
      if (mounted) state = state.copyWith(isProcessingAction: false);
      return (withdrawal: null, error: msg);
    }
  }

  Future<String?> markPaid(int withdrawalId, String paymentReference) async {
    final res = await markPaidWithResult(withdrawalId, paymentReference);
    return res.error;
  }
}

final adminWithdrawalsNotifierProvider = StateNotifierProvider.autoDispose<
    AdminWithdrawalsNotifier, AdminWithdrawalsState>((ref) {
  return AdminWithdrawalsNotifier(ref.watch(pointsAdminRepositoryProvider));
});

// ==========================================================
// PROVIDERS SISI USER (POIN & PENARIKAN — UNTUK TAHAP 4)
// ==========================================================

final userPointSummaryProvider =
    FutureProvider.autoDispose<PointSummaryModel>((ref) async {
  final repo = ref.watch(pointsAdminRepositoryProvider);
  return repo.getPointSummary();
});
