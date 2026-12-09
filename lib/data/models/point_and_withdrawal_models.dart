/// Model-model data terstruktur untuk Sistem Poin, Penarikan Dana (Withdrawal),
/// Statistik Dashboard Admin, dan Pengaturan Nilai Tukar dari REST API MySQL Laragon.
class PaginationMeta {
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  const PaginationMeta({
    this.page = 1,
    this.limit = 20,
    this.total = 0,
    this.totalPages = 1,
  });

  factory PaginationMeta.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PaginationMeta();
    return PaginationMeta(
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      total: (json['total'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
    );
  }

  bool get hasPrev => page > 1;
  bool get hasNext => page < totalPages;
}

class PointTransactionModel {
  final int id;
  final int userId;
  final int amount;
  final String type;
  final String reason;
  final String? referenceId;
  final int? adminId;
  final String? adminName;
  final int balanceAfter;
  final DateTime createdAt;

  const PointTransactionModel({
    required this.id,
    required this.userId,
    required this.amount,
    required this.type,
    required this.reason,
    this.referenceId,
    this.adminId,
    this.adminName,
    required this.balanceAfter,
    required this.createdAt,
  });

  factory PointTransactionModel.fromJson(Map<String, dynamic> json) {
    return PointTransactionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      type: (json['type'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      referenceId: json['referenceId']?.toString(),
      adminId: (json['adminId'] as num?)?.toInt(),
      adminName: json['adminName']?.toString(),
      balanceAfter: (json['balanceAfter'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse('${json['createdAt']}')?.toLocal() ?? DateTime.now(),
    );
  }

  bool get isPositive => amount > 0;

  String get typeLabel {
    switch (type) {
      case 'report_submit':
        return 'Reward Laporan Biota';
      case 'report_verified':
        return 'Bonus Laporan Terverifikasi';
      case 'quiz_reward':
        return 'Reward Kuis Konservasi';
      case 'badge_bonus':
        return 'Bonus Lencana';
      case 'admin_add':
        return 'Penambahan oleh Admin';
      case 'admin_deduct':
        return 'Pengurangan oleh Admin';
      case 'withdraw_hold':
        return 'Penahanan Saldo Penarikan';
      case 'withdraw_refund':
        return 'Pengembalian Saldo Penarikan';
      default:
        return type;
    }
  }
}

class PointSummaryModel {
  final int points;
  final double estimatedRupiah;
  final double pointToIdrRate;
  final int minWithdrawPoints;
  final int maxPendingWithdrawals;
  final List<String> activePaymentMethods;

  const PointSummaryModel({
    required this.points,
    required this.estimatedRupiah,
    required this.pointToIdrRate,
    required this.minWithdrawPoints,
    required this.maxPendingWithdrawals,
    required this.activePaymentMethods,
  });

  factory PointSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawMethods = json['activePaymentMethods'];
    final methods = rawMethods is List
        ? rawMethods.map((e) => e.toString()).toList()
        : <String>['DANA', 'GOPAY', 'OVO', 'SHOPEEPAY', 'BANK_TRANSFER'];

    return PointSummaryModel(
      points: (json['points'] as num?)?.toInt() ?? 0,
      estimatedRupiah: (json['estimatedRupiah'] as num?)?.toDouble() ?? 0.0,
      pointToIdrRate: (json['pointToIdrRate'] as num?)?.toDouble() ?? 100.0,
      minWithdrawPoints: (json['minWithdrawPoints'] as num?)?.toInt() ?? 100,
      maxPendingWithdrawals:
          (json['maxPendingWithdrawals'] as num?)?.toInt() ?? 2,
      activePaymentMethods: methods,
    );
  }
}

class WithdrawalModel {
  final int id;
  final int userId;
  final String? userName;
  final String? userEmail;
  final int pointsUsed;
  final double exchangeRateSnapshot;
  final double amountRupiah;
  final String method;
  final String? bankName;
  final String accountNumber; // Masked untuk user biasa, penuh untuk Admin
  final String maskedAccountNumber;
  final String accountHolderName;
  final String status; // pending, approved, rejected, paid
  final String? rejectionReason;
  final String? paymentReference;
  final String payoutProvider;
  final int? processedByAdminId;
  final String? processedByAdminName;
  final DateTime? approvedAt;
  final DateTime? rejectedAt;
  final DateTime? paidAt;
  final DateTime createdAt;

  const WithdrawalModel({
    required this.id,
    required this.userId,
    this.userName,
    this.userEmail,
    required this.pointsUsed,
    required this.exchangeRateSnapshot,
    required this.amountRupiah,
    required this.method,
    this.bankName,
    required this.accountNumber,
    required this.maskedAccountNumber,
    required this.accountHolderName,
    required this.status,
    this.rejectionReason,
    this.paymentReference,
    this.payoutProvider = 'MANUAL',
    this.processedByAdminId,
    this.processedByAdminName,
    this.approvedAt,
    this.rejectedAt,
    this.paidAt,
    required this.createdAt,
  });

  factory WithdrawalModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseOpt(dynamic v) =>
        v != null ? DateTime.tryParse(v.toString())?.toLocal() : null;

    return WithdrawalModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      userName: json['userName']?.toString(),
      userEmail: json['userEmail']?.toString(),
      pointsUsed: (json['pointsUsed'] as num?)?.toInt() ?? 0,
      exchangeRateSnapshot:
          (json['exchangeRateSnapshot'] as num?)?.toDouble() ?? 100.0,
      amountRupiah: (json['amountRupiah'] as num?)?.toDouble() ?? 0.0,
      method: (json['method'] ?? 'DANA').toString(),
      bankName: json['bankName']?.toString(),
      accountNumber: (json['accountNumber'] ?? '****').toString(),
      maskedAccountNumber: (json['maskedAccountNumber'] ?? '****').toString(),
      accountHolderName: (json['accountHolderName'] ?? '-').toString(),
      status: (json['status'] ?? 'pending').toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      paymentReference: json['paymentReference']?.toString(),
      payoutProvider: (json['payoutProvider'] ?? 'MANUAL').toString(),
      processedByAdminId: (json['processedByAdminId'] as num?)?.toInt(),
      processedByAdminName: json['processedByAdminName']?.toString(),
      approvedAt: parseOpt(json['approvedAt']),
      rejectedAt: parseOpt(json['rejectedAt']),
      paidAt: parseOpt(json['paidAt']),
      createdAt:
          DateTime.tryParse('${json['createdAt']}')?.toLocal() ?? DateTime.now(),
    );
  }

  String get displayMethod =>
      method == 'BANK_TRANSFER' ? 'Transfer Bank (${bankName ?? '-'})' : method;

  String get statusLabel {
    switch (status) {
      case 'pending':
        return 'Menunggu Review';
      case 'approved':
        return 'Disetujui (Proses Bayar)';
      case 'paid':
        return 'Sudah Dibayar';
      case 'rejected':
        return 'Ditolak (Poin Kembali)';
      default:
        return status;
    }
  }
}

class AdminStatsModel {
  final int totalUsers;
  final int totalPointsCirculating;
  final int totalPointsRedeemed;
  final double totalRupiahPaid;
  final int pendingWithdrawalsCount;
  final int approvedWithdrawalsCount;

  const AdminStatsModel({
    required this.totalUsers,
    required this.totalPointsCirculating,
    required this.totalPointsRedeemed,
    required this.totalRupiahPaid,
    required this.pendingWithdrawalsCount,
    required this.approvedWithdrawalsCount,
  });

  factory AdminStatsModel.fromJson(Map<String, dynamic> json) {
    return AdminStatsModel(
      totalUsers: (json['totalUsers'] as num?)?.toInt() ?? 0,
      totalPointsCirculating:
          (json['totalPointsCirculating'] as num?)?.toInt() ?? 0,
      totalPointsRedeemed: (json['totalPointsRedeemed'] as num?)?.toInt() ?? 0,
      totalRupiahPaid: (json['totalRupiahPaid'] as num?)?.toDouble() ?? 0.0,
      pendingWithdrawalsCount:
          (json['pendingWithdrawalsCount'] as num?)?.toInt() ?? 0,
      approvedWithdrawalsCount:
          (json['approvedWithdrawalsCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class PayoutSettingsModel {
  final double pointToIdrRate;
  final int minWithdrawPoints;
  final int maxPendingWithdrawals;
  final List<String> activePaymentMethods;

  const PayoutSettingsModel({
    required this.pointToIdrRate,
    required this.minWithdrawPoints,
    required this.maxPendingWithdrawals,
    required this.activePaymentMethods,
  });

  factory PayoutSettingsModel.fromJson(Map<String, dynamic> json) {
    final rawMethods = json['activePaymentMethods'];
    final methods = rawMethods is List
        ? rawMethods.map((e) => e.toString()).toList()
        : <String>['DANA', 'GOPAY', 'OVO', 'SHOPEEPAY', 'BANK_TRANSFER'];

    return PayoutSettingsModel(
      pointToIdrRate: (json['pointToIdrRate'] as num?)?.toDouble() ?? 100.0,
      minWithdrawPoints: (json['minWithdrawPoints'] as num?)?.toInt() ?? 100,
      maxPendingWithdrawals:
          (json['maxPendingWithdrawals'] as num?)?.toInt() ?? 2,
      activePaymentMethods: methods,
    );
  }
}
