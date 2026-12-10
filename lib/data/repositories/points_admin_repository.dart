import 'package:seaward/data/models/point_and_withdrawal_models.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/data/services/api_client_service.dart';

class PaginatedResult<T> {
  final List<T> items;
  final PaginationMeta pagination;

  const PaginatedResult({
    required this.items,
    required this.pagination,
  });
}

class AdminUserDetailResult {
  final UserModel user;
  final List<PointTransactionModel> transactions;
  final PaginationMeta pagination;

  const AdminUserDetailResult({
    required this.user,
    required this.transactions,
    required this.pagination,
  });
}

class AdminSyncUsersResult {
  final String source;
  final bool hasServiceAccount;
  final int totalProcessed;
  final int insertedCount;
  final int updatedCount;
  final int totalUsersInMysql;

  const AdminSyncUsersResult({
    required this.source,
    required this.hasServiceAccount,
    required this.totalProcessed,
    required this.insertedCount,
    required this.updatedCount,
    required this.totalUsersInMysql,
  });

  factory AdminSyncUsersResult.fromJson(Map<String, dynamic> json) {
    return AdminSyncUsersResult(
      source: (json['source'] ?? 'none').toString(),
      hasServiceAccount: json['hasServiceAccount'] == true,
      totalProcessed: (json['totalProcessed'] as num?)?.toInt() ?? 0,
      insertedCount: (json['insertedCount'] as num?)?.toInt() ?? 0,
      updatedCount: (json['updatedCount'] as num?)?.toInt() ?? 0,
      totalUsersInMysql: (json['totalUsersInMysql'] as num?)?.toInt() ?? 0,
    );
  }
}

class PointsAdminRepository {
  final ApiClientService _apiClient;

  PointsAdminRepository({ApiClientService? apiClient})
      : _apiClient = apiClient ?? ApiClientService();

  // ==========================================================
  // ENDPOINT SISI USER (POIN & PENARIKAN)
  // ==========================================================

  Future<PointSummaryModel> getPointSummary() async {
    final res = await _apiClient.get('/points/summary');
    return PointSummaryModel.fromJson(
      (res['data'] as Map<String, dynamic>?) ?? <String, dynamic>{},
    );
  }

  Future<PaginatedResult<PointTransactionModel>> getMyPointHistory({
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _apiClient.get(
      '/points/history',
      queryParameters: {'page': page, 'limit': limit},
    );
    final list = (res['data'] as List<dynamic>? ?? [])
        .map((e) => PointTransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return PaginatedResult(
      items: list,
      pagination: PaginationMeta.fromJson(
        res['pagination'] as Map<String, dynamic>?,
      ),
    );
  }

  Future<({int? balanceAfter, int amountAdded, bool alreadyClaimed})>
      claimActivityPointsDetailed({
    required String type,
    required int amount,
    required String reason,
    required String referenceId,
  }) async {
    final res = await _apiClient.post(
      '/points/claim-activity',
      body: {
        'type': type,
        'amount': amount,
        'reason': reason,
        'referenceId': referenceId,
      },
    );
    final data = res['data'] as Map<String, dynamic>?;
    return (
      balanceAfter: (data?['balanceAfter'] as num?)?.toInt(),
      amountAdded: (data?['amountAdded'] as num?)?.toInt() ?? 0,
      alreadyClaimed: data?['alreadyClaimed'] == true,
    );
  }

  Future<int?> claimActivityPoints({
    required String type,
    required int amount,
    required String reason,
    required String referenceId,
  }) async {
    final result = await claimActivityPointsDetailed(
      type: type,
      amount: amount,
      reason: reason,
      referenceId: referenceId,
    );
    return result.balanceAfter;
  }

  Future<({WithdrawalModel withdrawal, int remainingPoints})> createWithdrawal({
    required int pointsUsed,
    required String method,
    String? bankName,
    required String accountNumber,
    required String accountHolderName,
  }) async {
    final res = await _apiClient.post(
      '/withdrawals',
      body: {
        'pointsUsed': pointsUsed,
        'method': method,
        if (bankName != null && bankName.trim().isNotEmpty)
          'bankName': bankName.trim(),
        'accountNumber': accountNumber.trim(),
        'accountHolderName': accountHolderName.trim(),
      },
    );

    final data = (res['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final wdJson =
        (data['withdrawal'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final remaining = (data['remainingPoints'] as num?)?.toInt() ?? 0;

    return (
      withdrawal: WithdrawalModel.fromJson(wdJson),
      remainingPoints: remaining,
    );
  }

  Future<PaginatedResult<WithdrawalModel>> getMyWithdrawals({
    String? status,
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _apiClient.get(
      '/withdrawals/my',
      queryParameters: {
        if (status != null && status.isNotEmpty && status != 'all')
          'status': status,
        'page': page,
        'limit': limit,
      },
    );
    final list = (res['data'] as List<dynamic>? ?? [])
        .map((e) => WithdrawalModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return PaginatedResult(
      items: list,
      pagination: PaginationMeta.fromJson(
        res['pagination'] as Map<String, dynamic>?,
      ),
    );
  }

  // ==========================================================
  // ENDPOINT SISI ADMIN (STATISTIK, USER, POIN, PENARIKAN, SETTINGS)
  // ==========================================================

  Future<AdminStatsModel> getAdminStats() async {
    final res = await _apiClient.get('/admin/stats');
    return AdminStatsModel.fromJson(
      (res['data'] as Map<String, dynamic>?) ?? <String, dynamic>{},
    );
  }

  Future<PaginatedResult<UserModel>> getAdminUsers({
    String? search,
    String? role,
    String? status,
    int page = 1,
    int limit = 15,
  }) async {
    final res = await _apiClient.get(
      '/admin/users',
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (role != null && role.isNotEmpty && role != 'all') 'role': role,
        if (status != null && status.isNotEmpty && status != 'all')
          'status': status,
        'page': page,
        'limit': limit,
      },
    );

    final list = (res['data'] as List<dynamic>? ?? [])
        .map((e) => UserModel.fromMysqlJson(e as Map<String, dynamic>))
        .toList();

    return PaginatedResult(
      items: list,
      pagination: PaginationMeta.fromJson(
        res['pagination'] as Map<String, dynamic>?,
      ),
    );
  }

  Future<AdminUserDetailResult> getAdminUserDetail(
    int mysqlUserId, {
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _apiClient.get(
      '/admin/users/$mysqlUserId',
      queryParameters: {'page': page, 'limit': limit},
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final userJson =
        (data['user'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final txList = (data['transactions'] as List<dynamic>? ?? [])
        .map((e) => PointTransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return AdminUserDetailResult(
      user: UserModel.fromMysqlJson(userJson),
      transactions: txList,
      pagination: PaginationMeta.fromJson(
        data['pagination'] as Map<String, dynamic>?,
      ),
    );
  }

  Future<void> adjustUserPoints({
    required int mysqlUserId,
    required int amount,
    required String reason,
  }) async {
    await _apiClient.post(
      '/admin/users/$mysqlUserId/points',
      body: {
        'amount': amount,
        'reason': reason.trim(),
      },
    );
  }

  Future<void> updateUserAccountStatus({
    required int mysqlUserId,
    required String statusAkun,
  }) async {
    await _apiClient.put(
      '/admin/users/$mysqlUserId/status',
      body: {'statusAkun': statusAkun},
    );
  }

  /// Menarik & menyinkronkan user lama dari Firebase Authentication (jika
  /// `backend/serviceAccountKey.json` ada) dan/atau koleksi Firestore `Pengguna`
  /// ke tabel `users` MySQL dalam satu kali klik.
  Future<AdminSyncUsersResult> syncUsersFromFirebase({
    List<UserModel> firestoreUsers = const [],
  }) async {
    final payloadUsers = firestoreUsers
        .where((u) => u.id.trim().isNotEmpty && u.email.trim().isNotEmpty)
        .map(
          (u) => <String, dynamic>{
            'firebaseUid': u.id.trim(),
            'email': u.email.trim(),
            'nama': u.nama.trim(),
            'foto': u.foto,
            'nomorTelepon': u.nomorTelepon,
            'latarBelakang': u.latarBelakang,
            'authProviders': u.authProviders,
            'statusAkun': u.statusAkun,
            'role': u.isAdmin ? 'admin' : 'user',
          },
        )
        .toList();

    final res = await _apiClient.post(
      '/admin/users/sync-firebase',
      body: {'users': payloadUsers},
    );

    return AdminSyncUsersResult.fromJson(
      (res['data'] as Map<String, dynamic>?) ?? <String, dynamic>{},
    );
  }

  Future<PaginatedResult<WithdrawalModel>> getAdminWithdrawals({
    String? status,
    String? search,
    int page = 1,
    int limit = 15,
  }) async {
    final res = await _apiClient.get(
      '/admin/withdrawals',
      queryParameters: {
        if (status != null && status.isNotEmpty && status != 'all')
          'status': status,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'page': page,
        'limit': limit,
      },
    );
    final list = (res['data'] as List<dynamic>? ?? [])
        .map((e) => WithdrawalModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return PaginatedResult(
      items: list,
      pagination: PaginationMeta.fromJson(
        res['pagination'] as Map<String, dynamic>?,
      ),
    );
  }

  Future<WithdrawalModel> approveWithdrawal(int withdrawalId) async {
    final res = await _apiClient.post('/admin/withdrawals/$withdrawalId/approve');
    return WithdrawalModel.fromJson(
      (res['data'] as Map<String, dynamic>?) ?? <String, dynamic>{},
    );
  }

  Future<WithdrawalModel> rejectWithdrawal({
    required int withdrawalId,
    required String reason,
  }) async {
    final res = await _apiClient.post(
      '/admin/withdrawals/$withdrawalId/reject',
      body: {'reason': reason.trim()},
    );
    return WithdrawalModel.fromJson(
      (res['data'] as Map<String, dynamic>?) ?? <String, dynamic>{},
    );
  }

  Future<WithdrawalModel> markWithdrawalPaid({
    required int withdrawalId,
    required String paymentReference,
  }) async {
    final res = await _apiClient.post(
      '/admin/withdrawals/$withdrawalId/paid',
      body: {'paymentReference': paymentReference.trim()},
    );
    return WithdrawalModel.fromJson(
      (res['data'] as Map<String, dynamic>?) ?? <String, dynamic>{},
    );
  }

  Future<PayoutSettingsModel> getAdminSettings() async {
    final res = await _apiClient.get('/admin/settings');
    return PayoutSettingsModel.fromJson(
      (res['data'] as Map<String, dynamic>?) ?? <String, dynamic>{},
    );
  }

  Future<PayoutSettingsModel> updateAdminSettings({
    required double pointToIdrRate,
    required int minWithdrawPoints,
    required int maxPendingWithdrawals,
    required List<String> activePaymentMethods,
  }) async {
    final res = await _apiClient.put(
      '/admin/settings',
      body: {
        'pointToIdrRate': pointToIdrRate,
        'minWithdrawPoints': minWithdrawPoints,
        'maxPendingWithdrawals': maxPendingWithdrawals,
        'activePaymentMethods': activePaymentMethods,
      },
    );
    return PayoutSettingsModel.fromJson(
      (res['data'] as Map<String, dynamic>?) ?? <String, dynamic>{},
    );
  }
}
