import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/presentation/widgets/public_report_card.dart';
import 'package:seaward/viewmodels/home_viewmodel.dart';

class PublicReportsScreen extends ConsumerWidget {
  const PublicReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final publicReportsAsync = ref.watch(publicReportsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Publik Terverifikasi'),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
          // Privacy Explanation Banner (BR-12, NFR-08)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: AppColors.teal.withValues(alpha: 0.1),
            child: Row(
              children: [
                const Icon(Icons.shield_outlined, color: AppColors.teal, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Demi keselamatan satwa liar, laporan publik hanya menampilkan area perkiraan (~11 km). Identitas pelapor dan koordinat tepat dirahasiakan.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: publicReportsAsync.when(
              data: (reports) {
                if (reports.isEmpty) {
                  return const EmptyStateWidget(
                    icon: Icons.public_off,
                    title: 'Belum Ada Laporan Publik',
                    description: 'Laporan yang telah diverifikasi oleh tim admin akan tampil di halaman ini.',
                  );
                }

                return ListView.builder(
                  padding: AppSpacing.pageScrollPadding(
                    context,
                    horizontal: 0,
                    top: 8,
                  ),
                  itemCount: reports.length,
                  itemBuilder: (context, index) {
                    final report = reports[index];
                    return PublicReportCard(
                      report: report,
                      onTap: () {
                        _showPublicReportDetailDialog(context, report);
                      },
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Gagal memuat: $err')),
            ),
          ),
        ],
        ),
      ),
    );
  }

  void _showPublicReportDetailDialog(BuildContext context, report) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(report.namaLokalBiota ?? 'Biota Laut Terverifikasi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kawasan: ${report.areaPerkiraan}', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Jumlah: ${report.jumlahIndividu} individu (${report.kondisi})'),
            const SizedBox(height: 12),
            const Text(
              'Catatan: Sesuai aturan konservasi, rincian lokasi presisi dan data pelapor sengaja tidak disediakan kepada publik.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ],
      ),
    );
  }
}
