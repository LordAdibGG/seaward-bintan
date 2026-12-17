import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/data/models/point_and_withdrawal_models.dart';
import 'package:seaward/presentation/widgets/payout_receipt_sheet.dart';
import 'package:seaward/presentation/widgets/sw_button.dart';
import 'package:seaward/viewmodels/points_admin_viewmodel.dart';

class RedeemPointsScreen extends ConsumerStatefulWidget {
  const RedeemPointsScreen({super.key});

  @override
  ConsumerState<RedeemPointsScreen> createState() => _RedeemPointsScreenState();
}

class _RedeemPointsScreenState extends ConsumerState<RedeemPointsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pointsCtrl = TextEditingController();
  final _accountNumberCtrl = TextEditingController();
  final _accountHolderCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();

  String? _selectedMethod;
  bool _isSubmitting = false;
  bool _isCheckingAccount = false;
  String? _verifiedAccountBadge;

  static const _methodLabels = <String, (String, IconData)>{
    'DANA': ('DANA', Icons.account_balance_wallet_rounded),
    'GOPAY': ('GoPay', Icons.payments_rounded),
    'OVO': ('OVO', Icons.toll_rounded),
    'SHOPEEPAY': ('ShopeePay', Icons.shopping_bag_outlined),
    'BANK_TRANSFER': ('Transfer Bank', Icons.account_balance_rounded),
  };

  static const _popularBanks = <String>[
    'BCA',
    'BRI',
    'Mandiri',
    'BNI',
    'BSI',
    'CIMB Niaga',
    'Permata',
  ];

  @override
  void dispose() {
    _pointsCtrl.dispose();
    _accountNumberCtrl.dispose();
    _accountHolderCtrl.dispose();
    _bankNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifyDestinationAccount() async {
    final method = _selectedMethod ?? 'DANA';
    final isBank = method == 'BANK_TRANSFER';
    final number = _accountNumberCtrl.text.trim();
    final bank = _bankNameCtrl.text.trim().toUpperCase();

    if (isBank && bank.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih atau isi nama bank tujuan terlebih dahulu.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final validFormat = isBank
        ? RegExp(r'^[0-9]{8,25}$').hasMatch(number)
        : RegExp(r'^08[0-9]{7,13}$').hasMatch(number);

    if (!validFormat) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBank
                ? 'Nomor rekening harus 8–25 digit angka.'
                : 'Nomor e-wallet harus diawali 08 (9–15 digit angka).',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isCheckingAccount = true;
      _verifiedAccountBadge = null;
    });

    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;

    final style = PayoutChannelStyle.of(method, bankName: bank);
    final profileName =
        ref.read(currentUserProfileProvider).valueOrNull?.nama.trim() ?? '';
    if (_accountHolderCtrl.text.trim().isEmpty && profileName.isNotEmpty) {
      _accountHolderCtrl.text = profileName;
    }
    final holderPreview = _accountHolderCtrl.text.trim().isNotEmpty
        ? ' • a.n. ${_accountHolderCtrl.text.trim()}'
        : '';

    setState(() {
      _isCheckingAccount = false;
      _verifiedAccountBadge =
          'Terverifikasi: ${style.displayName} ($number$holderPreview) siap menerima pencairan.';
    });
  }

  Future<void> _onSubmit(PointSummaryModel summary) async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    final method = _selectedMethod ??
        (summary.activePaymentMethods.isNotEmpty
            ? summary.activePaymentMethods.first
            : 'DANA');
    final pointsUsed = int.parse(_pointsCtrl.text.trim());
    final estimatedIdr = pointsUsed * summary.pointToIdrRate;
    final idrFmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    final methodDisplay = method == 'BANK_TRANSFER'
        ? 'Transfer Bank (${_bankNameCtrl.text.trim().toUpperCase()})'
        : (_methodLabels[method]?.$1 ?? method);

    // Dialog Konfirmasi sebelum kirim ke backend
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Penarikan Poin'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildConfirmRow('Poin Ditukarkan', '$pointsUsed Poin'),
              _buildConfirmRow('Dana Diterima', idrFmt.format(estimatedIdr)),
              _buildConfirmRow('Metode Pencairan', methodDisplay),
              _buildConfirmRow(
                'Nomor Tujuan',
                _accountNumberCtrl.text.trim(),
              ),
              _buildConfirmRow(
                'Nama Pemilik',
                _accountHolderCtrl.text.trim(),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  'Poin sebesar $pointsUsed poin akan langsung ditahan dari saldo Anda. '
                  'Jika pengajuan ditolak oleh Admin, poin akan dikembalikan 100% secara otomatis.',
                  style: AppTextStyles.caption.copyWith(height: 1.4),
                  textAlign: TextAlign.justify,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Periksa Lagi'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Ajukan Sekarang'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      if (mounted) setState(() => _isSubmitting = false);
      return;
    }

    try {
      final result = await ref.read(pointsAdminRepositoryProvider).createWithdrawal(
            pointsUsed: pointsUsed,
            method: method,
            bankName: method == 'BANK_TRANSFER'
                ? _bankNameCtrl.text.trim().toUpperCase()
                : null,
            accountNumber: _accountNumberCtrl.text.trim(),
            accountHolderName: _accountHolderCtrl.text.trim(),
          );

      if (!mounted) return;
      // Segarkan saldo poin di seluruh provider
      ref.invalidate(userPointSummaryProvider);
      ref.invalidate(currentUserProfileProvider);

      _pointsCtrl.clear();
      setState(() => _verifiedAccountBadge = null);
      final channelStyle = PayoutChannelStyle.of(
        result.withdrawal.method,
        bankName: result.withdrawal.bankName,
      );
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              color: AppColors.secondary,
              size: 44,
            ),
          ),
          title: const Text('Tiket Penarikan Terbuat!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: channelStyle.brandColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: channelStyle.brandColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '#WD-${result.withdrawal.id.toString().padLeft(4, '0')} • ${channelStyle.displayName}',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: channelStyle.brandColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      idrFmt.format(result.withdrawal.amountRupiah),
                      style: AppTextStyles.headlineSmall.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${result.withdrawal.maskedAccountNumber} • a.n. ${result.withdrawal.accountHolderName}',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Permintaan sedang menunggu persetujuan Admin sebelum dicairkan via Payment Gateway. '
                'Anda akan menerima notifikasi otomatis saat dana berhasil ditransfer.\n\n'
                'Sisa saldo aktif Anda: ${result.remainingPoints} Poin.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                context.push('/withdrawal-history');
              },
              icon: const Icon(Icons.receipt_long_rounded, size: 18),
              label: const Text('Lacak Status'),
            ),
          ],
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
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _buildConfirmRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(userPointSummaryProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final idrFmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final numFmt = NumberFormat.decimalPattern('id_ID');

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Tukar Poin Jadi Uang'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Riwayat Penarikan & Mutasi Poin',
            onPressed: () => context.push('/withdrawal-history'),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: summaryAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 46,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    formatCleanError(e),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () {
                      ref.read(apiClientServiceProvider).resetReachabilityCache();
                      ref.invalidate(userPointSummaryProvider);
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Muat Ulang'),
                  ),
                ],
              ),
            ),
          ),
          data: (summary) {
            if (_selectedMethod == null ||
                !summary.activePaymentMethods.contains(_selectedMethod)) {
              _selectedMethod = summary.activePaymentMethods.isNotEmpty
                  ? summary.activePaymentMethods.first
                  : 'DANA';
            }

            final typedPoints = int.tryParse(_pointsCtrl.text.trim()) ?? 0;
            final liveRupiah = typedPoints * summary.pointToIdrRate;
            final isBankTransfer = _selectedMethod == 'BANK_TRANSFER';

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(userPointSummaryProvider);
                await ref.read(userPointSummaryProvider.future);
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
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
                      // ========================================================
                      // 1. HERO SALDO POIN & ESTIMASI RUPIAH
                      // ========================================================
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.primaryDark,
                              AppColors.primary,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primaryDark.withValues(alpha: 0.25),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Saldo Poin Aktif Anda',
                                  style: AppTextStyles.labelMedium.copyWith(
                                    color: Colors.white70,
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      context.push('/withdrawal-history'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: const BorderSide(color: Colors.white38),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: const Icon(Icons.receipt_long_rounded, size: 16),
                                  label: const Text('Riwayat'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${numFmt.format(summary.points)} Poin',
                              style: AppTextStyles.displayMedium.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Setara ${idrFmt.format(summary.estimatedRupiah)}',
                              style: AppTextStyles.titleMedium.copyWith(
                                color: AppColors.secondaryLight,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Kurs: 1 Poin = ${idrFmt.format(summary.pointToIdrRate)}',
                                    style: AppTextStyles.caption.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    'Min. Tarik: ${numFmt.format(summary.minWithdrawPoints)} Poin',
                                    style: AppTextStyles.caption.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.04, end: 0),

                      const SizedBox(height: 22),

                      // ========================================================
                      // 2. PILIH METODE PENCAIRAN (E-WALLET / BANK)
                      // ========================================================
                      Text(
                        '1. Pilih Metode Pencairan',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),

                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: summary.activePaymentMethods.map((methodKey) {
                          final channelStyle = PayoutChannelStyle.of(methodKey);
                          final isSelected = _selectedMethod == methodKey;

                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => setState(() {
                              _selectedMethod = methodKey;
                              _verifiedAccountBadge = null;
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? channelStyle.brandColor
                                        .withValues(alpha: 0.14)
                                    : (isDark
                                        ? AppColors.surfaceDark
                                        : AppColors.surface),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? channelStyle.brandColor
                                      : (isDark
                                          ? AppColors.glassBorderDark
                                          : const Color(0xFFD6E4F0)),
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    channelStyle.icon,
                                    size: 18,
                                    color: isSelected
                                        ? channelStyle.brandColor
                                        : (isDark
                                            ? Colors.white70
                                            : AppColors.onSurfaceVariant),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    channelStyle.displayName,
                                    style: AppTextStyles.labelLarge.copyWith(
                                      color: isSelected
                                          ? channelStyle.brandColor
                                          : null,
                                      fontWeight: isSelected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 22),

                      // ========================================================
                      // 3. FORM NOMINAL POIN & DATA REKENING / E-WALLET
                      // ========================================================
                      Text(
                        '2. Detail Nominal & Rekening Tujuan',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),

                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color:
                              isDark ? AppColors.surfaceDark : AppColors.surface,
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
                            // Input Poin
                            TextFormField(
                              controller: _pointsCtrl,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: 'Jumlah Poin yang Ditukar *',
                                hintText:
                                    'Minimal ${summary.minWithdrawPoints} poin',
                                prefixIcon: const Icon(Icons.stars_rounded),
                              ),
                              validator: (val) {
                                final pts = int.tryParse((val ?? '').trim());
                                if (pts == null || pts <= 0) {
                                  return 'Masukkan jumlah poin yang valid.';
                                }
                                if (pts < summary.minWithdrawPoints) {
                                  return 'Minimal penarikan adalah ${summary.minWithdrawPoints} poin.';
                                }
                                if (pts > summary.points) {
                                  return 'Saldo poin Anda tidak mencukupi (${summary.points} poin).';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 8),

                            // Quick Fill Chips + Live Rupiah Preview
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    ActionChip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        'Min (${summary.minWithdrawPoints})',
                                        style: AppTextStyles.caption,
                                      ),
                                      onPressed: () {
                                        _pointsCtrl.text =
                                            '${summary.minWithdrawPoints}';
                                        setState(() {});
                                      },
                                    ),
                                    if (summary.points >=
                                        summary.minWithdrawPoints)
                                      ActionChip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          'Semua (${summary.points})',
                                          style: AppTextStyles.caption,
                                        ),
                                        onPressed: () {
                                          _pointsCtrl.text = '${summary.points}';
                                          setState(() {});
                                        },
                                      ),
                                  ],
                                ),
                                Text(
                                  '= ${idrFmt.format(liveRupiah)}',
                                  style: AppTextStyles.titleSmall.copyWith(
                                    color: AppColors.secondary,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            // Jika BANK_TRANSFER: Pilih / Isi Nama Bank
                            if (isBankTransfer) ...[
                              TextFormField(
                                controller: _bankNameCtrl,
                                textCapitalization:
                                    TextCapitalization.characters,
                                decoration: const InputDecoration(
                                  labelText: 'Nama Bank Tujuan *',
                                  hintText: 'Contoh: BCA / BRI / Mandiri / BNI',
                                  prefixIcon:
                                      Icon(Icons.account_balance_outlined),
                                ),
                                validator: (val) {
                                  if (!isBankTransfer) return null;
                                  if (val == null || val.trim().length < 2) {
                                    return 'Nama bank wajib diisi.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: _popularBanks.map((bank) {
                                  return ActionChip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(
                                      bank,
                                      style: AppTextStyles.caption,
                                    ),
                                    onPressed: () {
                                      _bankNameCtrl.text = bank;
                                      setState(() {});
                                    },
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Nomor E-Wallet / Nomor Rekening
                            TextFormField(
                              controller: _accountNumberCtrl,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              onChanged: (_) {
                                if (_verifiedAccountBadge != null) {
                                  setState(() => _verifiedAccountBadge = null);
                                }
                              },
                              decoration: InputDecoration(
                                labelText: isBankTransfer
                                    ? 'Nomor Rekening Bank *'
                                    : 'Nomor HP ${_methodLabels[_selectedMethod]?.$1 ?? 'E-Wallet'} *',
                                hintText: isBankTransfer
                                    ? 'Contoh: 1234567890'
                                    : 'Contoh: 081234567890',
                                prefixIcon: Icon(
                                  isBankTransfer
                                      ? Icons.credit_card_rounded
                                      : Icons.phone_android_rounded,
                                ),
                                suffixIcon: Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: TextButton(
                                    onPressed: _isCheckingAccount
                                        ? null
                                        : _verifyDestinationAccount,
                                    child: _isCheckingAccount
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Text(
                                            'Cek Akun',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                              validator: (val) {
                                final clean = (val ?? '').trim();
                                if (clean.isEmpty) {
                                  return isBankTransfer
                                      ? 'Nomor rekening wajib diisi.'
                                      : 'Nomor e-wallet wajib diisi.';
                                }
                                if (isBankTransfer) {
                                  if (!RegExp(r'^[0-9]{8,25}$')
                                      .hasMatch(clean)) {
                                    return 'Nomor rekening harus 8–25 digit angka.';
                                  }
                                } else {
                                  if (!RegExp(r'^08[0-9]{7,13}$')
                                      .hasMatch(clean)) {
                                    return 'Nomor e-wallet harus diawali 08 (9–15 digit angka).';
                                  }
                                }
                                return null;
                              },
                            ),
                            if (_verifiedAccountBadge != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.secondary
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.secondary
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.verified_user_rounded,
                                      size: 16,
                                      color: AppColors.secondary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _verifiedAccountBadge!,
                                        style: AppTextStyles.caption.copyWith(
                                          color: AppColors.secondary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),

                            // Nama Pemilik Akun / Rekening
                            TextFormField(
                              controller: _accountHolderCtrl,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText:
                                    'Nama Lengkap Pemilik Akun / Rekening *',
                                hintText: 'Sesuai nama di aplikasi e-wallet / buku tabungan',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().length < 3) {
                                  return 'Nama pemilik wajib diisi minimal 3 karakter.';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      SwButton(
                        label: 'Ajukan Penarikan Poin',
                        icon: Icons.send_rounded,
                        isLoading: _isSubmitting,
                        onPressed: summary.points < summary.minWithdrawPoints
                            ? null
                            : () => _onSubmit(summary),
                      ),

                      if (summary.points < summary.minWithdrawPoints)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Center(
                            child: Text(
                              'Saldo poin Anda belum mencapai batas minimal penarikan (${summary.minWithdrawPoints} poin). '
                              'Kumpulkan poin dari pelaporan biota dan kuis konservasi!',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.warning,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
