import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/core/utils/wib_date_utils.dart';
import 'package:seaward/presentation/widgets/public_report_card.dart';
import 'package:seaward/presentation/widgets/status_badge.dart';
import 'package:seaward/viewmodels/report_history_viewmodel.dart';

class ReportHistoryScreen extends ConsumerStatefulWidget {
  const ReportHistoryScreen({super.key});

  @override
  ConsumerState<ReportHistoryScreen> createState() => _ReportHistoryScreenState();
}

class _ReportHistoryScreenState extends ConsumerState<ReportHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(currentUserProfileProvider).valueOrNull;
      final uid = user?.id ?? FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        ref.read(reportHistoryViewModelProvider.notifier).loadUserReports(uid);
      }
    });
  }

  void _showDeleteDialog({
    required String reportId,
    required String status,
    required bool isDraft,
    required String userId,
  }) {
    if (status == AppConstants.statusVerified) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Tidak Dapat Dihapus'),
          content: const Text(
            'Laporan berstatus Terverifikasi tidak dapat dihapus oleh pengguna '
            'untuk menjaga keutuhan data pemantauan sains dan konservasi laut.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Laporan?'),
        content: Text(
          isDraft
              ? 'Draf laporan ini akan dihapus dari perangkat Anda.'
              : 'Laporan berstatus "$status" akan dihapus permanen. Perhatian: Penghapusan tidak mengembalikan kuota harian.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              Navigator.pop(ctx);
              final deleted = await ref
                  .read(reportHistoryViewModelProvider.notifier)
                  .deleteReport(
                    reportId: reportId,
                    userId: userId,
                    status: status,
                    isDraft: isDraft,
                  );
              if (!mounted) return;
              if (deleted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Laporan telah dihapus.')),
                );
              } else {
                final err = ref.read(reportHistoryViewModelProvider).errorMessage;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(err ?? 'Gagal menghapus laporan.'),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProfileAsync = ref.watch(currentUserProfileProvider);
    final user = userProfileAsync.valueOrNull;
    final fbUser = FirebaseAuth.instance.currentUser;
    final effectiveUserId = user?.id ?? fbUser?.uid;
    final historyState = ref.watch(reportHistoryViewModelProvider);

    if (effectiveUserId == null) {
      if (userProfileAsync.isLoading) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }
      return Scaffold(
        appBar: AppBar(title: const Text('Riwayat Laporan Saya')),
        body: EmptyStateWidget(
          icon: Icons.lock_outline,
          title: 'Belum Masuk Akun',
          description: 'Silakan masuk ke akun Anda terlebih dahulu untuk melihat riwayat laporan.',
          actionLabel: 'Masuk Sekarang',
          onAction: () => context.push('/login'),
        ),
      );
    }

    final remoteReportsAsync = ref.watch(userReportsStreamProvider(effectiveUserId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Laporan Saya'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'Sinkronkan Draf',
            onPressed: () async {
              await ref.read(draftSyncServiceProvider).syncPendingDrafts();
              await ref.read(reportHistoryViewModelProvider.notifier).loadUserReports(effectiveUserId);
            },
          ),
        ],
      ),
      body: remoteReportsAsync.when(
        data: (remoteReports) {
          final drafts = historyState.items;
          final allItemsCount = drafts.length + remoteReports.length;

          if (allItemsCount == 0) {
            return EmptyStateWidget(
              icon: Icons.assignment_outlined,
              title: 'Belum Ada Laporan',
              description: 'Anda belum pernah mengirimkan laporan perjumpaan biota laut.',
              actionLabel: 'Buat Laporan Sekarang',
              onAction: () => context.go('/report'),
            );
          }

          return SafeArea(
            top: false,
            child: ListView(
              padding: AppSpacing.pageScrollPadding(
                context,
                horizontal: 0,
                top: 12,
              ),
            children: [
              // 1. Local Drafts Section (FR-13, FR-14)
              if (drafts.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_off, size: 18, color: AppColors.statusDraft),
                      const SizedBox(width: 8),
                      Text(
                        'Draf Lokal (Belum Terkirim)',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.statusDraft,
                        ),
                      ),
                    ],
                  ),
                ),
                ...drafts.map((draft) {
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    elevation: 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: AppColors.statusDraft.withValues(alpha: 0.5)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  draft.namaBiota ?? 'Biota Laut (Draf)',
                                  style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                              ReportStatusBadge(status: draft.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Area: ${draft.areaPerkiraan}',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Waktu: ${WibDateUtils.formatIndonesianDateTime(draft.waktuPengamatan)}',
                            style: AppTextStyles.bodySmall.copyWith(color: Colors.grey[600]),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                                label: const Text('Hapus Draf', style: TextStyle(color: AppColors.error)),
                                onPressed: () {
                                  _showDeleteDialog(
                                    reportId: draft.id,
                                    status: draft.status,
                                    isDraft: true,
                                    userId: effectiveUserId,
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const Divider(height: 24),
              ],

              // 2. Server Reports Section (Menunggu, Terverifikasi, Ditolak)
              if (remoteReports.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_done, size: 18, color: AppColors.primaryBlue),
                      const SizedBox(width: 8),
                      Text(
                        'Laporan Terkirim ke Server',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
                ...remoteReports.map((report) {
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    elevation: 2,
                    child: InkWell(
                      onTap: () {
                        context.push('/report-detail/${report.id}', extra: report);
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    report.idBiota != null ? 'Biota Teridentifikasi' : 'Belum Diketahui',
                                    style: AppTextStyles.titleSmall.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                ReportStatusBadge(status: report.statusVerifikasi),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Area: ${report.areaPerkiraan}',
                              style: AppTextStyles.bodyMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Waktu: ${WibDateUtils.formatIndonesianDateTime(report.waktuPengamatan)}',
                              style: AppTextStyles.bodySmall.copyWith(color: Colors.grey[600]),
                            ),

                            // If rejected, display reason & BR-15 purge notice
                            if (report.statusVerifikasi == AppConstants.statusRejected &&
                                report.alasanPenolakan != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.error.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Alasan Penolakan:',
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: AppColors.error,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      report.alasanPenolakan!,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: Theme.of(context).colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Catatan: Foto pada laporan ditolak dihapus otomatis 30 hari setelah verifikasi.',
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed: () {
                                    context.push('/report-detail/${report.id}', extra: report);
                                  },
                                  child: const Text('Lihat Detail Lengkap'),
                                ),
                                if (report.statusVerifikasi != AppConstants.statusVerified)
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: AppColors.error),
                                    tooltip: 'Hapus Laporan',
                                    onPressed: () {
                                      _showDeleteDialog(
                                        reportId: report.id,
                                        status: report.statusVerifikasi,
                                        isDraft: false,
                                        userId: effectiveUserId,
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) {
          final drafts = historyState.items;
          if (drafts.isNotEmpty) {
            return SafeArea(
              top: false,
              child: ListView(
                padding: AppSpacing.pageScrollPadding(
                  context,
                  horizontal: 0,
                  top: 12,
                ),
                children: [
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: AppColors.primaryBlue),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Menampilkan data offline/lokal.',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_off, size: 18, color: AppColors.statusDraft),
                      const SizedBox(width: 8),
                      Text(
                        'Draf Lokal (Belum Terkirim)',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.statusDraft,
                        ),
                      ),
                    ],
                  ),
                ),
                ...drafts.map((draft) {
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    elevation: 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: AppColors.statusDraft.withValues(alpha: 0.5)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  draft.namaBiota ?? 'Biota Laut (Draf)',
                                  style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                              ReportStatusBadge(status: draft.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text('Area: ${draft.areaPerkiraan}', style: AppTextStyles.bodySmall),
                          const SizedBox(height: 4),
                          Text(
                            'Waktu: ${WibDateUtils.formatIndonesianDateTime(draft.waktuPengamatan)}',
                            style: AppTextStyles.bodySmall.copyWith(color: Colors.grey[600]),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                                label: const Text('Hapus Draf', style: TextStyle(color: AppColors.error)),
                                onPressed: () => _showDeleteDialog(
                                  reportId: draft.id,
                                  status: draft.status,
                                  isDraft: true,
                                  userId: effectiveUserId,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
              ),
            );
          }
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.assignment_outlined, size: 48, color: Colors.grey),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada riwayat laporan.',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$err',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
