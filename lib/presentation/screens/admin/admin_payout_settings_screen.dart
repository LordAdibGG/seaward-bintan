import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/presentation/widgets/sw_button.dart';
import 'package:seaward/viewmodels/points_admin_viewmodel.dart';

class AdminPayoutSettingsScreen extends ConsumerStatefulWidget {
  const AdminPayoutSettingsScreen({super.key});

  @override
  ConsumerState<AdminPayoutSettingsScreen> createState() =>
      _AdminPayoutSettingsScreenState();
}

class _AdminPayoutSettingsScreenState
    extends ConsumerState<AdminPayoutSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _rateCtrl = TextEditingController();
  final _minPointsCtrl = TextEditingController();
  final _maxPendingCtrl = TextEditingController();

  static const _allMethods = <String, String>{
    'DANA': 'DANA E-Wallet',
    'GOPAY': 'GoPay',
    'OVO': 'OVO',
    'SHOPEEPAY': 'ShopeePay',
    'BANK_TRANSFER': 'Transfer Rekening Bank (BCA, BRI, Mandiri, BNI, BSI)',
  };

  final Set<String> _selectedMethods = <String>{};
  bool _isInitialized = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _rateCtrl.dispose();
    _minPointsCtrl.dispose();
    _maxPendingCtrl.dispose();
    super.dispose();
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedMethods.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal 1 metode pembayaran yang aktif.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final rate = double.parse(_rateCtrl.text.trim());
      final minPts = int.parse(_minPointsCtrl.text.trim());
      final maxPend = int.parse(_maxPendingCtrl.text.trim());

      await ref.read(pointsAdminRepositoryProvider).updateAdminSettings(
            pointToIdrRate: rate,
            minWithdrawPoints: minPts,
            maxPendingWithdrawals: maxPend,
            activePaymentMethods: _selectedMethods.toList(),
          );

      if (!mounted) return;
      ref.invalidate(adminPayoutSettingsProvider);
      ref.invalidate(userPointSummaryProvider);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengaturan penukaran poin berhasil disimpan!'),
          backgroundColor: AppColors.secondary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(formatCleanError(e)),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(adminPayoutSettingsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final idrFmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Pengaturan Nilai Tukar Poin'),
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: settingsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(formatCleanError(e), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => ref.invalidate(adminPayoutSettingsProvider),
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          ),
          data: (settings) {
            if (!_isInitialized) {
              final r = settings.pointToIdrRate;
              _rateCtrl.text = r == r.roundToDouble()
                  ? r.toStringAsFixed(0)
                  : r.toString();
              _minPointsCtrl.text = settings.minWithdrawPoints.toString();
              _maxPendingCtrl.text = settings.maxPendingWithdrawals.toString();
              _selectedMethods
                ..clear()
                ..addAll(settings.activePaymentMethods);
              _isInitialized = true;
            }

            final currentRate = double.tryParse(_rateCtrl.text.trim()) ?? 0;
            final currentMinPts = int.tryParse(_minPointsCtrl.text.trim()) ?? 0;
            final minRupiah = currentRate * currentMinPts;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.pagePaddingH,
                18,
                AppSpacing.pagePaddingH,
                bottomPadding + 48,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Live Preview Banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primaryDark, AppColors.primary],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Simulasi Nilai Tukar Saat Ini',
                            style: AppTextStyles.caption.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '1 Poin = ${idrFmt.format(currentRate)}',
                            style: AppTextStyles.headlineSmall.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Minimal Penarikan: $currentMinPts Poin (${idrFmt.format(minRupiah)})',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? AppColors.glassBorderDark
                              : const Color(0xFFE2ECF5),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Parameter Nilai Tukar & Batas Penarikan',
                            style: AppTextStyles.titleSmall.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _rateCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Nilai Tukar 1 Poin dalam Rupiah (Rp) *',
                              hintText: 'Contoh: 100',
                              prefixIcon: Icon(Icons.currency_exchange_rounded),
                            ),
                            validator: (val) {
                              final v = double.tryParse((val ?? '').trim());
                              if (v == null || v <= 0) {
                                return 'Masukkan nilai Rupiah lebih dari 0.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _minPointsCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Minimal Poin untuk Tarik Dana *',
                              hintText: 'Contoh: 100',
                              prefixIcon:
                                  Icon(Icons.vertical_align_bottom_rounded),
                            ),
                            validator: (val) {
                              final v = int.tryParse((val ?? '').trim());
                              if (v == null || v < 1) {
                                return 'Masukkan bilangan bulat >= 1.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _maxPendingCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText:
                                  'Maksimal Antrean Penarikan Aktif per User *',
                              hintText: 'Contoh: 2',
                              prefixIcon: Icon(Icons.layers_outlined),
                            ),
                            validator: (val) {
                              final v = int.tryParse((val ?? '').trim());
                              if (v == null || v < 1 || v > 20) {
                                return 'Masukkan angka antara 1 hingga 20.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? AppColors.glassBorderDark
                              : const Color(0xFFE2ECF5),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Metode Pembayaran / Pencairan yang Aktif',
                            style: AppTextStyles.titleSmall.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final entry in _allMethods.entries)
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                entry.value,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              value: _selectedMethods.contains(entry.key),
                              activeColor: AppColors.primary,
                              onChanged: (checked) {
                                setState(() {
                                  if (checked == true) {
                                    _selectedMethods.add(entry.key);
                                  } else {
                                    _selectedMethods.remove(entry.key);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    SwButton(
                      label: 'Simpan Pengaturan',
                      icon: Icons.save_outlined,
                      isLoading: _isSaving,
                      onPressed: _onSave,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
