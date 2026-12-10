import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/core/utils/validators.dart';
import 'package:seaward/core/utils/wib_date_utils.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/data/models/report_model.dart';
import 'package:seaward/presentation/widgets/app_image_widget.dart';
import 'package:seaward/presentation/widgets/status_badge.dart';
import 'package:seaward/viewmodels/admin_viewmodel.dart';

class AdminVerifyScreen extends ConsumerStatefulWidget {
  final ReportModel report;

  const AdminVerifyScreen({super.key, required this.report});

  @override
  ConsumerState<AdminVerifyScreen> createState() => _AdminVerifyScreenState();
}

class _AdminVerifyScreenState extends ConsumerState<AdminVerifyScreen> {
  bool _br11Confirmed = false;
  BiotaModel? _correctedBiota;
  final _reasonController = TextEditingController();
  late final Future<List<dynamic>> _detailsFuture;

  @override
  void initState() {
    super.initState();
    final reportRepo = ref.read(reportRepositoryProvider);
    _detailsFuture = Future.wait([
      reportRepo.getExactLocation(widget.report.id),
      reportRepo.getReportPhotos(widget.report.id),
    ]);
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _showRejectDialog(String adminId) {
    _reasonController.clear();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak Laporan'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Alasan penolakan wajib diisi (minimal 10 karakter) agar dapat dibaca pelapor:',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Alasan Penolakan *',
                  hintText: 'Misal: Foto tidak jelas, bukan biota langka, lokasi di luar perairan Bintan...',
                ),
                validator: Validators.validateRejectionReason,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx);
                await ref.read(adminViewModelProvider.notifier).rejectReport(
                      reportId: widget.report.id,
                      adminId: adminId,
                      reason: _reasonController.text.trim(),
                      reporterUserId: widget.report.idPengguna,
                    );
                if (!mounted) return;
                final err = ref.read(adminViewModelProvider).errorMessage;
                if (err != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err), backgroundColor: AppColors.error),
                  );
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Laporan berhasil ditolak.')),
                );
                context.pop();
              }
            },
            child: const Text('Tolak Laporan'),
          ),
        ],
      ),
    );
  }

  void _showRevokeDialog(String adminId) {
    _reasonController.clear();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tarik Laporan Terverifikasi'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Penarikan laporan akan segera menghapus laporan dari daftar publik dan mengubah status laporan menjadi Ditolak.\n\n'
                'Alasan penarikan wajib diisi (minimal 10 karakter):',
                style: TextStyle(fontSize: 13, height: 1.3),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Alasan Penarikan Laporan *',
                  hintText: 'Misal: Foto belakangan terindikasi memuat wajah atau penanda lokasi presisi...',
                ),
                validator: Validators.validateRejectionReason,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx);
                await ref.read(adminViewModelProvider.notifier).revokeReport(
                      reportId: widget.report.id,
                      adminId: adminId,
                      reason: _reasonController.text.trim(),
                      reporterUserId: widget.report.idPengguna,
                    );
                if (!mounted) return;
                final err = ref.read(adminViewModelProvider).errorMessage;
                if (err != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err), backgroundColor: AppColors.error),
                  );
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Laporan telah ditarik dari publik.')),
                );
                context.pop();
              }
            },
            child: const Text('Tarik Laporan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminState = ref.watch(adminViewModelProvider);
    final allBiotaAsync = ref.watch(allBiotaListProvider);
    final List<BiotaModel> allBiotaList = allBiotaAsync.valueOrNull ?? [];
    final user = ref.watch(currentUserProfileProvider).valueOrNull;

    final isAlreadyVerified = widget.report.statusVerifikasi == AppConstants.statusVerified;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi Laporan'),
      ),
      body: FutureBuilder(
        future: _detailsFuture,
        builder: (builderCtx, AsyncSnapshot<List<dynamic>> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Gagal memuat detail lokasi/foto laporan: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final exactLoc = snapshot.data?[0] as ExactLocationModel?;
          final photos = snapshot.data?[1] as List<ReportPhotoModel>? ?? [];
          final photoUrls = photos.map((p) => p.urlFoto).toList();

          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: AppSpacing.pageScrollPadding(
                context,
                horizontal: 20,
                top: 20,
              ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Photos Viewer
                if (photos.isNotEmpty)
                  SizedBox(
                    height: 220,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: photos.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: AppImageWidget(
                              imageSource: photos[index].urlFoto,
                              width: 280,
                              fit: BoxFit.cover,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Status Saat Ini:', style: AppTextStyles.titleSmall),
                    ReportStatusBadge(status: widget.report.statusVerifikasi),
                  ],
                ),
                const Divider(height: 24),

                // Location Details (Visible to Admin NFR-14)
                Text(
                  'Lokasi Presisi Laporan (Pemeriksaan Admin)',
                  style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  exactLoc != null
                      ? 'Latitude: ${exactLoc.latitude.toStringAsFixed(6)}°, Longitude: ${exactLoc.longitude.toStringAsFixed(6)}°'
                      : 'Memuat titik lokasi...',
                  style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  'Area Publik: ${widget.report.areaPerkiraan}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),

                Text(
                  'Waktu Pengamatan: ${WibDateUtils.formatIndonesianDateTime(widget.report.waktuPengamatan)}',
                  style: AppTextStyles.bodyMedium,
                ),
                Text(
                  'Jumlah: ${widget.report.jumlahIndividu} (${widget.report.kondisi})',
                  style: AppTextStyles.bodyMedium,
                ),
                if (widget.report.catatan?.isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  Text('Catatan Pelapor: ${widget.report.catatan}'),
                ],
                const Divider(height: 32),

                // Species Identification Correction
                Text(
                  'Koreksi Spesies Biota (Bila pelapor keliru)',
                  style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<BiotaModel?>(
                  isExpanded: true,
                  initialValue: _correctedBiota,
                  decoration: const InputDecoration(
                    hintText: 'Pilih spesies yang benar (opsional)',
                    prefixIcon: Icon(Icons.edit_note),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text(
                        '-- Gunakan Pilihan Asli --',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    ...allBiotaList.map((b) => DropdownMenuItem(
                          value: b,
                          child: Text(
                            '${b.namaLokal} (${b.namaIlmiah})',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        )),
                  ],
                  onChanged: (val) {
                    setState(() => _correctedBiota = val);
                  },
                ),
                const SizedBox(height: 20),

                // BR-11 Mandatory Photo Inspection Checkbox (MANDATORY before Verify)
                if (!isAlreadyVerified) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _br11Confirmed
                          ? AppColors.teal.withValues(alpha: 0.1)
                          : AppColors.warning.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _br11Confirmed ? AppColors.teal : AppColors.warning,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _br11Confirmed,
                          onChanged: (val) {
                            setState(() => _br11Confirmed = val ?? false);
                          },
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() => _br11Confirmed = !_br11Confirmed);
                            },
                            child: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'Saya telah memeriksa secara cermat bahwa foto TIDAK MEMUAT wajah manusia, data pribadi, atau penanda lokasi yang jelas.',
                                style: AppTextStyles.bodySmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Action Buttons
                if (!isAlreadyVerified) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _showRejectDialog(user?.id ?? 'admin'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Tolak Laporan'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: FilledButton(
                          onPressed: (_br11Confirmed && !adminState.isLoading)
                              ? () async {
                                  final originalBiotaName = allBiotaList
                                      .where((b) => b.id == widget.report.idBiota)
                                      .map((b) => b.namaLokal)
                                      .firstOrNull;
                                  await ref.read(adminViewModelProvider.notifier).verifyReport(
                                        reportId: widget.report.id,
                                        adminId: user?.id ?? 'admin',
                                        report: widget.report,
                                        photoUrls: photoUrls,
                                        correctedBiotaId: _correctedBiota?.id,
                                        correctedBiotaName:
                                            _correctedBiota?.namaLokal ?? originalBiotaName,
                                        br11PhotoConfirmed: _br11Confirmed,
                                      );
                                  if (!context.mounted) return;
                                  final err = ref.read(adminViewModelProvider).errorMessage;
                                  if (err != null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(err),
                                        backgroundColor: AppColors.error,
                                      ),
                                    );
                                    return;
                                  }
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Laporan berhasil diverifikasi dan dipublikasikan!'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                  context.pop();
                                }
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.success,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: adminState.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Text('Verifikasi Laporan'),
                        ),
                      ),
                    ],
                  ),
                  if (!_br11Confirmed)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '* Centang kotak pemeriksaan foto untuk mengaktifkan tombol verifikasi.',
                        style: TextStyle(color: Colors.orange[800], fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ] else ...[
                  // Revoke button if already verified
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.error,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.undo),
                      label: const Text('Tarik Laporan Terverifikasi'),
                      onPressed: () => _showRevokeDialog(user?.id ?? 'admin'),
                    ),
                  ),
                ],
              ],
            ),
            ),
          );
        },
      ),
    );
  }
}
