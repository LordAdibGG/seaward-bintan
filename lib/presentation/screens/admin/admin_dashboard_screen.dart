import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/data/models/report_model.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/viewmodels/auth_viewmodel.dart';
import 'package:seaward/viewmodels/points_admin_viewmodel.dart';

final adminReportsSummaryProvider = StreamProvider.autoDispose<List<ReportModel>>((ref) {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getAdminReportsStream();
});

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminStatsProvider);
    final reportsAsync = ref.watch(adminReportsSummaryProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final rupiahFormat = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final numberFormat = NumberFormat.decimalPattern('id_ID');

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Dashboard Administrator'),
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud_sync_rounded),
            tooltip: 'Sinkronkan User Firebase ke MySQL',
            onPressed: () async {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('Menyinkronkan akun pengguna dari Firebase...'),
                    duration: Duration(seconds: 2),
                  ),
                );
              try {
                final fsUsers = await ref
                    .read(firestoreServiceProvider)
                    .getAllUsersStream()
                    .first
                    .timeout(const Duration(seconds: 6))
                    .catchError((_) => const <UserModel>[]);
                final result = await ref
                    .read(pointsAdminRepositoryProvider)
                    .syncUsersFromFirebase(
                      firestoreUsers: fsUsers,
                    );
                if (!context.mounted) return;
                ref.invalidate(adminStatsProvider);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        result.totalProcessed > 0
                            ? 'Sinkronisasi selesai: +${result.insertedCount} user baru (Total: ${result.totalUsersInMysql} user).'
                            : (result.hasServiceAccount || kReleaseMode
                                ? 'Semua user Firebase sudah tersinkron (Total: ${result.totalUsersInMysql}).'
                                : 'Konfigurasi Firebase Admin SDK pada backend belum lengkap untuk penarikan seluruh akun lama.'),
                      ),
                      backgroundColor: result.totalProcessed > 0
                          ? AppColors.success
                          : AppColors.primaryDark,
                    ),
                  );
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text('Gagal sinkron user: ${formatCleanError(e)}'),
                        backgroundColor: AppColors.error,
                      ),
                    );
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Segarkan Statistik',
            onPressed: () {
              ref.read(apiClientServiceProvider).resetReachabilityCache();
              ref.invalidate(adminStatsProvider);
              ref.invalidate(adminReportsSummaryProvider);
            },
          ),
          IconButton(
            icon: const Icon(Icons.explore_outlined),
            tooltip: 'Buka Beranda Aplikasi',
            onPressed: () => context.go('/home'),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Keluar Sesi Admin',
            onPressed: () async {
              await ref.read(authViewModelProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(adminStatsProvider);
            await ref.read(adminStatsProvider.future);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.pagePaddingH,
              18,
              AppSpacing.pagePaddingH,
              bottomPadding + 48,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ==========================================================
                // 1. RINGKASAN PENGGUNA, POIN, & PENARIKAN (MYSQL LARAGON)
                // ==========================================================
                Text(
                  'Ringkasan Sistem Poin & Pengguna (MySQL)',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),

                statsAsync.when(
                  data: (stats) => GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.42,
                    children: [
                      _buildKpiCard(
                        title: 'Total Pengguna',
                        value: numberFormat.format(stats.totalUsers),
                        subtitle: 'Terdaftar di MySQL',
                        icon: Icons.people_alt_rounded,
                        color: AppColors.primary,
                        isDark: isDark,
                      ),
                      _buildKpiCard(
                        title: 'Poin Beredar',
                        value: '${numberFormat.format(stats.totalPointsCirculating)} Poin',
                        subtitle: 'Saldo aktif seluruh user',
                        icon: Icons.stars_rounded,
                        color: AppColors.secondary,
                        isDark: isDark,
                      ),
                      _buildKpiCard(
                        title: 'Poin Sudah Ditukar',
                        value: '${numberFormat.format(stats.totalPointsRedeemed)} Poin',
                        subtitle: rupiahFormat.format(stats.totalRupiahPaid),
                        icon: Icons.payments_rounded,
                        color: const Color(0xFF0D9488),
                        isDark: isDark,
                      ),
                      _buildKpiCard(
                        title: 'Penarikan Pending',
                        value: '${stats.pendingWithdrawalsCount}',
                        subtitle: stats.approvedWithdrawalsCount > 0
                            ? '+ ${stats.approvedWithdrawalsCount} siap transfer'
                            : 'Menunggu verifikasi Admin',
                        icon: Icons.hourglass_top_rounded,
                        color: stats.pendingWithdrawalsCount > 0
                            ? AppColors.warning
                            : AppColors.primaryDark,
                        isDark: isDark,
                      ),
                    ],
                  ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.04, end: 0),
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.error),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gagal memuat statistik MySQL',
                          style: AppTextStyles.titleSmall.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatCleanError(e),
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 26),

                // ==========================================================
                // 2. MENU MANAJEMEN POIN, USER & PENARIKAN DANA
                // ==========================================================
                Text(
                  'Manajemen Pengguna, Poin & Penarikan Dana',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),

                _buildMenuCard(
                  context,
                  title: 'Kelola Pengguna & Poin Manual',
                  description:
                      'Cari user, lihat detail & mutasi poin append-only, serta tambah/kurangi poin wajib alasan.',
                  icon: Icons.manage_accounts_rounded,
                  color: AppColors.primary,
                  isDark: isDark,
                  onTap: () async {
                    await context.push('/admin/users');
                    ref.invalidate(adminStatsProvider);
                  },
                ),
                const SizedBox(height: 10),

                _buildMenuCard(
                  context,
                  title: 'Kelola Penarikan Dana (Withdrawals)',
                  description:
                      'Tinjau pengajuan DANA/GoPay/OVO/ShopeePay/Bank: Setujui, Tolak (auto-refund), atau Tandai Sudah Dibayar.',
                  icon: Icons.account_balance_wallet_rounded,
                  color: AppColors.secondary,
                  isDark: isDark,
                  onTap: () async {
                    await context.push('/admin/withdrawals');
                    ref.invalidate(adminStatsProvider);
                  },
                ),
                const SizedBox(height: 10),

                _buildMenuCard(
                  context,
                  title: 'Pengaturan Nilai Tukar & Metode Bayar',
                  description:
                      'Atur nilai Rupiah per poin, minimal poin penarikan, dan metode pencairan yang aktif.',
                  icon: Icons.tune_rounded,
                  color: AppColors.primaryDark,
                  isDark: isDark,
                  onTap: () => context.push('/admin/payout-settings'),
                ),

                const SizedBox(height: 28),

                // ==========================================================
                // 3. MANAJEMEN KONSERVASI SEAWARD (FITUR EKSISTING TETAP UTUH)
                // ==========================================================
                Text(
                  'Manajemen Konservasi Biota Laut SeaWard',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),

                reportsAsync.when(
                  data: (reports) {
                    final pendingCount = reports
                        .where(
                            (r) => r.statusVerifikasi == AppConstants.statusPending)
                        .length;
                    final verifiedCount = reports
                        .where((r) =>
                            r.statusVerifikasi == AppConstants.statusVerified)
                        .length;
                    final rejectedCount = reports
                        .where((r) =>
                            r.statusVerifikasi == AppConstants.statusRejected)
                        .length;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildMiniReportStat(
                              'Menunggu',
                              '$pendingCount',
                              AppColors.statusPending,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildMiniReportStat(
                              'Terverifikasi',
                              '$verifiedCount',
                              AppColors.statusVerified,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildMiniReportStat(
                              'Ditolak',
                              '$rejectedCount',
                              AppColors.statusRejected,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),

                _buildMenuCard(
                  context,
                  title: 'Verifikasi Laporan Temuan Biota',
                  description:
                      'Periksa bukti foto lapangan, koordinat presisi, dan validasi spesies.',
                  icon: Icons.checklist_rtl_rounded,
                  color: AppColors.primaryBlue,
                  isDark: isDark,
                  onTap: () => context.push('/admin/reports'),
                ),
                const SizedBox(height: 10),

                _buildMenuCard(
                  context,
                  title: 'Kelola Katalog Biota Laut',
                  description:
                      'Tambah, perbarui, dan kelola daftar spesies biota laut dilindungi.',
                  icon: Icons.menu_book_rounded,
                  color: AppColors.teal,
                  isDark: isDark,
                  onTap: () => context.push('/admin/catalog'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: color.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(
              fontSize: 11,
              color: isDark
                  ? AppColors.onSurfaceVariantDark
                  : AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniReportStat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.glassBorderDark : const Color(0xFFE2ECF5),
        ),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(
          title,
          style: AppTextStyles.titleSmall.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            description,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.onSurfaceVariantDark
                  : AppColors.onSurfaceVariant,
            ),
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
