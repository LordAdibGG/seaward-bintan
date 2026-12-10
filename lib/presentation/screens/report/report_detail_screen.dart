import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/core/utils/wib_date_utils.dart';
import 'package:seaward/data/models/report_model.dart';
import 'package:seaward/presentation/widgets/app_image_widget.dart';
import 'package:seaward/presentation/widgets/status_badge.dart';
import 'package:seaward/viewmodels/report_history_viewmodel.dart';

class ReportDetailScreen extends ConsumerStatefulWidget {
  final String reportId;
  final ReportModel? report;

  const ReportDetailScreen({
    super.key,
    required this.reportId,
    this.report,
  });

  @override
  ConsumerState<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends ConsumerState<ReportDetailScreen> {
  late final Future<List<dynamic>> _detailsFuture;

  @override
  void initState() {
    super.initState();
    final reportRepo = ref.read(reportRepositoryProvider);
    _detailsFuture = Future.wait([
      reportRepo.getExactLocation(widget.reportId),
      reportRepo.getReportPhotos(widget.reportId),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProfileProvider).valueOrNull;
    final userReports = user != null
        ? ref.watch(userReportsStreamProvider(user.id)).valueOrNull
        : null;
    final effectiveReport = widget.report ??
        userReports?.where((r) => r.id == widget.reportId).firstOrNull;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Detail Laporan'),
      ),
      body: FutureBuilder(
        future: _detailsFuture,
        builder: (context, AsyncSnapshot<List<dynamic>> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Gagal memuat detail laporan: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final exactLoc = snapshot.data?[0] as ExactLocationModel?;
          final photos = snapshot.data?[1] as List<ReportPhotoModel>? ?? [];
          final status = effectiveReport?.statusVerifikasi ?? 'menunggu';
          final isVerified = status == AppConstants.statusVerified;
          final bottomPadding = MediaQuery.of(context).padding.bottom;

          return SafeArea(
            top: false,
            bottom: true,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.pagePaddingH,
                AppSpacing.pagePaddingH,
                AppSpacing.pagePaddingH,
                bottomPadding + 48,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ============================================================
                  // 1. HERO PHOTO (Radius 16dp sesuai Mockup Detail Laporan)
                  // ============================================================
                  if (photos.isNotEmpty)
                    SizedBox(
                      height: 220,
                      child: photos.length == 1
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                              child: SizedBox(
                                width: double.infinity,
                                child: AppImageWidget(
                                  imageSource: photos.first.urlFoto,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            )
                          : ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: photos.length,
                              itemBuilder: (context, index) {
                                return Padding(
                                  padding: const EdgeInsets.only(right: 12),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                                    child: AppImageWidget(
                                      imageSource: photos[index].urlFoto,
                                      width: 280,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                );
                              },
                            ),
                    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.04, end: 0)
                  else
                    Container(
                      height: 160,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                      ),
                      child: const Center(child: Text('Foto laporan tidak tersedia')),
                    ),

                  const SizedBox(height: 18),

                  // ============================================================
                  // 2. MAIN CONTENT CARD (Judul + Badge + Deskripsi + Lokasi + Tanggal)
                  // ============================================================
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                      border: Border.all(
                        color: isDark ? AppColors.glassBorderDark : const Color(0xFFE2ECF5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title & Status Pill Row
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                'Temuan Biota Laut',
                                style: AppTextStyles.headlineSmall.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ReportStatusBadge(status: status),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Description / Catatan
                        Text(
                          effectiveReport?.catatan?.isNotEmpty == true
                              ? effectiveReport!.catatan!
                              : 'Temuan ${effectiveReport?.jumlahIndividu ?? 1} individu dalam kondisi '
                                  '${AppConstants.biotaConditions[effectiveReport?.kondisi] ?? (effectiveReport?.kondisi ?? 'Sehat')} '
                                  'di perairan Pulau Bintan.',
                          textAlign: TextAlign.justify,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: isDark
                                ? AppColors.onSurfaceVariantDark
                                : AppColors.onSurfaceVariant,
                          ),
                        ),

                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Divider(height: 1),
                        ),

                        // Icon Row: Lokasi
                        _buildIconDetailTile(
                          icon: Icons.location_on_outlined,
                          label: 'Lokasi',
                          value: effectiveReport?.areaPerkiraan ?? 'Perairan Pesisir Bintan',
                          isDark: isDark,
                        ),
                        const SizedBox(height: 14),

                        // Icon Row: Tanggal
                        _buildIconDetailTile(
                          icon: Icons.calendar_today_outlined,
                          label: 'Tanggal',
                          value: effectiveReport != null
                              ? WibDateUtils.formatIndonesianDateTime(effectiveReport.waktuPengamatan)
                              : '-',
                          isDark: isDark,
                        ),
                        const SizedBox(height: 14),

                        // Icon Row: Kondisi & Jumlah
                        _buildIconDetailTile(
                          icon: Icons.waves_rounded,
                          label: 'Kondisi & Jumlah',
                          value:
                              '${effectiveReport?.jumlahIndividu ?? 1} Individu • ${AppConstants.biotaConditions[effectiveReport?.kondisi] ?? (effectiveReport?.kondisi ?? 'Sehat')}',
                          isDark: isDark,
                        ),

                        const SizedBox(height: 18),

                        // Status Verification Box (Sesuai Mockup)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.surfaceVariantDark
                                : const Color(0xFFF4F8FC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.glassBorderDark
                                  : const Color(0xFFD6E4F0),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Status',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: isDark
                                      ? AppColors.onSurfaceVariantDark
                                      : AppColors.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(
                                    isVerified
                                        ? Icons.check_circle_rounded
                                        : (status == AppConstants.statusRejected
                                            ? Icons.cancel_rounded
                                            : Icons.access_time_filled_rounded),
                                    size: 20,
                                    color: isVerified
                                        ? AppColors.primary
                                        : AppColors.getStatusColor(status),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      isVerified
                                          ? 'Terverifikasi oleh tim konservasi'
                                          : (status == AppConstants.statusRejected
                                              ? 'Laporan ditolak oleh verifikator'
                                              : 'Menunggu verifikasi tim konservasi'),
                                      style: AppTextStyles.labelLarge.copyWith(
                                        color: isVerified
                                            ? (isDark ? AppColors.secondaryLight : AppColors.primary)
                                            : AppColors.getStatusColor(status),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ).animate(delay: 80.ms).fadeIn(duration: 300.ms).slideY(begin: 0.04, end: 0),

                  const SizedBox(height: 14),

                  // ============================================================
                  // 3. EXACT LOCATION (Rahasia Pelapor & Admin)
                  // ============================================================
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Koordinat Presisi (Rahasia Pelapor & Admin)',
                                style: AppTextStyles.labelLarge.copyWith(
                                  color: isDark ? AppColors.secondaryLight : AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          exactLoc != null
                              ? '${exactLoc.latitude.toStringAsFixed(6)}° LU, ${exactLoc.longitude.toStringAsFixed(6)}° BT'
                              : 'Memuat koordinat tepat...',
                          style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Koordinat presisi tidak dipublikasikan ke pengguna umum demi melindungi lokasi satwa langka.',
                          style: AppTextStyles.caption.copyWith(
                            color: isDark
                                ? AppColors.onSurfaceVariantDark
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ).animate(delay: 140.ms).fadeIn(duration: 300.ms).slideY(begin: 0.04, end: 0),

                  // Rejection Notice if rejected
                  if (effectiveReport?.statusVerifikasi == AppConstants.statusRejected) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.error),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Alasan Penolakan Laporan:',
                            style: AppTextStyles.titleSmall.copyWith(
                              color: AppColors.error,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            effectiveReport?.alasanPenolakan ?? 'Tidak ada alasan khusus dicantumkan.',
                            textAlign: TextAlign.justify,
                            style: AppTextStyles.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Delete Button if not verified
                  if (effectiveReport?.statusVerifikasi != AppConstants.statusVerified && user != null)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.error, width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Hapus Laporan Ini'),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Konfirmasi Hapus'),
                              content: const Text(
                                'Apakah Anda yakin ingin menghapus laporan ini? Penghapusan tidak mengembalikan kuota harian.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Batal'),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(backgroundColor: AppColors.error),
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Hapus'),
                                ),
                              ],
                            ),
                          );

                          if (confirm == true) {
                            try {
                              await ref.read(reportRepositoryProvider).deleteReport(
                                    reportId: widget.reportId,
                                    userId: user.id,
                                    status: effectiveReport?.statusVerifikasi ?? 'menunggu',
                                  );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Laporan berhasil dihapus.')),
                              );
                              context.pop();
                            } catch (e) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Gagal menghapus laporan: $e'),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildIconDetailTile({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 18,
            color: isDark ? AppColors.secondaryLight : AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  color: isDark ? AppColors.onSurfaceVariantDark : AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
