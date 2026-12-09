import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/core/utils/wib_date_utils.dart';
import 'package:seaward/data/models/report_model.dart';
import 'package:seaward/presentation/screens/admin/admin_dashboard_screen.dart';
import 'package:seaward/presentation/widgets/status_badge.dart';

class AdminReportsScreen extends ConsumerStatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  ConsumerState<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends ConsumerState<AdminReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(adminReportsSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi Laporan Masuk'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primaryBlue,
          indicatorColor: AppColors.primaryBlue,
          tabs: const [
            Tab(text: 'Menunggu'),
            Tab(text: 'Terverifikasi'),
            Tab(text: 'Ditolak'),
          ],
        ),
      ),
      body: reportsAsync.when(
        data: (reports) {
          final pending = reports
              .where((r) => r.statusVerifikasi == AppConstants.statusPending)
              .toList();
          final verified = reports
              .where((r) => r.statusVerifikasi == AppConstants.statusVerified)
              .toList();
          final rejected = reports
              .where((r) => r.statusVerifikasi == AppConstants.statusRejected)
              .toList();

          return SafeArea(
            top: false,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildReportList(pending, 'Tidak ada laporan menunggu verifikasi.'),
                _buildReportList(verified, 'Tidak ada laporan terverifikasi.'),
                _buildReportList(rejected, 'Tidak ada laporan ditolak.'),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildReportList(List<ReportModel> list, String emptyMessage) {
    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(emptyMessage, style: AppTextStyles.bodyMedium),
        ),
      );
    }

    return ListView.builder(
      padding: AppSpacing.pageScrollPadding(
        context,
        horizontal: 0,
        top: 12,
      ),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final report = list[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          elevation: 2,
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(
              backgroundColor: AppColors.getStatusColor(report.statusVerifikasi).withValues(alpha: 0.15),
              child: Icon(
                Icons.assignment,
                color: AppColors.getStatusColor(report.statusVerifikasi),
              ),
            ),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    report.idBiota != null ? 'Spesies Diketahui' : 'Spesies Belum Diketahui',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                ReportStatusBadge(status: report.statusVerifikasi),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 6),
                Text('Area: ${report.areaPerkiraan}'),
                Text('Waktu: ${WibDateUtils.formatIndonesianDateTime(report.waktuPengamatan)}'),
                Text('Jumlah: ${report.jumlahIndividu} (${report.kondisi})'),
              ],
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              context.push('/admin/verify/${report.id}', extra: report);
            },
          ),
        );
      },
    );
  }
}
