import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/core/utils/wib_date_utils.dart';
import 'package:seaward/data/models/notification_model.dart';
import 'package:seaward/presentation/widgets/public_report_card.dart';
import 'package:seaward/viewmodels/notification_viewmodel.dart';

export 'package:seaward/viewmodels/notification_viewmodel.dart'
    show
        notificationsStreamProvider,
        unreadNotificationCountProvider,
        hasUnreadNotificationProvider,
        currentNotificationUserIdProvider;

class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
  bool _isMarkingAll = false;

  Future<void> _handleMarkAllAsRead(String userId) async {
    if (_isMarkingAll) return;
    setState(() => _isMarkingAll = true);

    try {
      final updatedCount = await ref
          .read(firestoreServiceProvider)
          .markAllNotificationsAsRead(userId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              updatedCount > 0
                  ? '$updatedCount notifikasi telah ditandai sebagai dibaca.'
                  : 'Seluruh notifikasi sudah berstatus dibaca.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menandai semua notifikasi sebagai dibaca. Periksa koneksi internet Anda ($e).',
            ),
            backgroundColor: AppColors.error,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isMarkingAll = false);
      }
    }
  }

  Future<void> _handleTapNotification(NotificationModel notification) async {
    if (!notification.dibaca) {
      try {
        await ref
            .read(firestoreServiceProvider)
            .markNotificationAsRead(notification.id);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('Gagal memperbarui status baca notifikasi: $e'),
                backgroundColor: AppColors.error,
              ),
            );
        }
      }
    }

    if (!mounted) return;
    if (notification.tipe == 'penarikan') {
      context.push('/withdrawal-history');
      return;
    }
    final reportId = notification.idLaporan;
    if (reportId != null && reportId.trim().isNotEmpty) {
      context.push('/report-detail/${reportId.trim()}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(currentNotificationUserIdProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notifikasi Laporan')),
        body: SafeArea(
          top: false,
          child: EmptyStateWidget(
            icon: Icons.lock_outline_rounded,
            title: 'Silakan Login Terlebih Dahulu',
            description:
                'Masuk ke akun SeaWard Anda untuk melihat pemberitahuan status verifikasi laporan.',
            actionLabel: 'Masuk Akun',
            onAction: () => context.push('/login'),
          ),
        ),
      );
    }

    final notifsAsync = ref.watch(notificationsStreamProvider(userId));
    final unreadCount = ref.watch(unreadNotificationCountProvider(userId));

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Notifikasi Laporan'),
        actions: [
          if (unreadCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: _isMarkingAll
                    ? null
                    : () => _handleMarkAllAsRead(userId),
                icon: _isMarkingAll
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.done_all_rounded, size: 18),
                label: const Text('Tandai Semua Dibaca'),
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: AppColors.primaryBlue.withValues(
                alpha: isDark ? 0.16 : 0.08,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color:
                        isDark ? AppColors.secondaryLight : AppColors.primaryBlue,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      unreadCount > 0
                          ? 'Anda memiliki $unreadCount notifikasi belum dibaca. Ketuk item atau pilih "Tandai Semua Dibaca".'
                          : 'Notifikasi muncul otomatis saat status laporan biota atau penarikan poin Anda diperbarui.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: notifsAsync.when(
                data: (notifs) {
                  if (notifs.isEmpty) {
                    return const EmptyStateWidget(
                      icon: Icons.notifications_none_rounded,
                      title: 'Belum Ada Notifikasi',
                      description:
                          'Pemberitahuan verifikasi atau pembaruan status laporan biota laut Anda akan tampil secara rapi di sini.',
                    );
                  }

                  return ListView.builder(
                    padding: AppSpacing.pageScrollPadding(
                      context,
                      horizontal: 0,
                      top: 10,
                    ),
                    itemCount: notifs.length,
                    itemBuilder: (context, index) {
                      final n = notifs[index];
                      final isUnread = !n.dibaca;
                      final isStatusReport = n.tipe == 'status_laporan';
                      final isWithdrawal = n.tipe == 'penarikan';
                      final accentColor = isWithdrawal
                          ? AppColors.secondary
                          : (isStatusReport
                              ? AppColors.primaryBlue
                              : AppColors.warning);

                      final cardBg = isUnread
                          ? (isDark
                              ? accentColor.withValues(alpha: 0.18)
                              : (isWithdrawal
                                  ? const Color(0xFFE9F8F2)
                                  : const Color(0xFFEAF3FB)))
                          : (isDark ? AppColors.surfaceDark : AppColors.surface);

                      final borderColor = isUnread
                          ? accentColor.withValues(
                              alpha: isDark ? 0.55 : 0.35,
                            )
                          : (isDark
                              ? AppColors.glassBorderDark
                              : const Color(0xFFE2ECF5));

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 5,
                        ),
                        color: cardBg,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.cardRadius),
                          side: BorderSide(
                            color: borderColor,
                            width: isUnread ? 1.4 : 1.0,
                          ),
                        ),
                        child: InkWell(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.cardRadius),
                          onTap: () => _handleTapNotification(n),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: accentColor.withValues(
                                    alpha: isUnread ? 0.2 : 0.1,
                                  ),
                                  child: Icon(
                                    isWithdrawal
                                        ? Icons.account_balance_wallet_rounded
                                        : (isStatusReport
                                            ? (isUnread
                                                ? Icons
                                                    .notifications_active_rounded
                                                : Icons
                                                    .check_circle_outline_rounded)
                                            : Icons.info_outline_rounded),
                                    size: 20,
                                    color: isUnread
                                        ? accentColor
                                        : accentColor.withValues(alpha: 0.7),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              n.judul,
                                              style: AppTextStyles.titleSmall
                                                  .copyWith(
                                                fontWeight: isUnread
                                                    ? FontWeight.w800
                                                    : FontWeight.w500,
                                                color: isUnread
                                                    ? (isDark
                                                        ? Colors.white
                                                        : AppColors.navy)
                                                    : (isDark
                                                        ? AppColors
                                                            .onSurfaceVariantDark
                                                        : AppColors
                                                            .onSurfaceVariant),
                                              ),
                                            ),
                                          ),
                                          if (isUnread) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              margin:
                                                  const EdgeInsets.only(top: 5),
                                              width: 8,
                                              height: 8,
                                              decoration: const BoxDecoration(
                                                color: AppColors.error,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        n.pesan,
                                        style: AppTextStyles.bodySmall.copyWith(
                                          fontWeight: isUnread
                                              ? FontWeight.w500
                                              : FontWeight.w400,
                                          color: isUnread
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .onSurface
                                              : (isDark
                                                  ? AppColors
                                                      .onSurfaceVariantDark
                                                  : AppColors.onSurfaceVariant),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        WibDateUtils.formatIndonesianDateTime(
                                          n.waktu,
                                        ),
                                        style: AppTextStyles.caption.copyWith(
                                          fontSize: 11,
                                          color: isDark
                                              ? AppColors.onSurfaceVariantDark
                                              : Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          size: 48,
                          color: AppColors.error,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Gagal memuat notifikasi: $err',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () =>
                              ref.invalidate(notificationsStreamProvider(userId)),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Muat Ulang'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
