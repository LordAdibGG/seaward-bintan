import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/core/utils/wib_date_utils.dart';
import 'package:seaward/data/models/point_and_withdrawal_models.dart';

/// Helper warna dan label brand metode pencairan (E-Wallet / Transfer Bank)
/// agar tampilan antarmuka penarikan dan struk terasa familiar dan realistis.
class PayoutChannelStyle {
  final String displayName;
  final Color brandColor;
  final IconData icon;
  final String subtitle;

  const PayoutChannelStyle({
    required this.displayName,
    required this.brandColor,
    required this.icon,
    required this.subtitle,
  });

  static PayoutChannelStyle of(String method, {String? bankName}) {
    switch (method.toUpperCase()) {
      case 'DANA':
        return const PayoutChannelStyle(
          displayName: 'DANA',
          brandColor: Color(0xFF108EE9),
          icon: Icons.account_balance_wallet_rounded,
          subtitle: 'Dompet Digital DANA Indonesia',
        );
      case 'GOPAY':
        return const PayoutChannelStyle(
          displayName: 'GoPay',
          brandColor: Color(0xFF00AA13),
          icon: Icons.payments_rounded,
          subtitle: 'Dompet Digital GoPay',
        );
      case 'OVO':
        return const PayoutChannelStyle(
          displayName: 'OVO',
          brandColor: Color(0xFF4C3494),
          icon: Icons.toll_rounded,
          subtitle: 'Dompet Digital OVO Cash',
        );
      case 'SHOPEEPAY':
        return const PayoutChannelStyle(
          displayName: 'ShopeePay',
          brandColor: Color(0xFFEE4D2D),
          icon: Icons.shopping_bag_rounded,
          subtitle: 'Dompet Digital ShopeePay',
        );
      case 'BANK_TRANSFER':
        final cleanBank = (bankName ?? '').trim().toUpperCase();
        return PayoutChannelStyle(
          displayName: cleanBank.isEmpty ? 'Transfer Bank' : 'Bank $cleanBank',
          brandColor: AppColors.primaryDark,
          icon: Icons.account_balance_rounded,
          subtitle: 'Transfer Antar Bank Indonesia (BI-FAST / RTOL)',
        );
      default:
        return PayoutChannelStyle(
          displayName: method,
          brandColor: AppColors.primary,
          icon: Icons.payments_outlined,
          subtitle: 'Metode Pencairan SeaWard',
        );
    }
  }
}

/// Menampilkan Struk Bukti Transfer Digital (E-Receipt) bergaya aplikasi
/// fintech/e-wallet lengkap dengan nomor referensi, stempel lunas, dan
/// label transparan untuk mode Sandbox Gateway.
Future<void> showPayoutReceiptSheet(
  BuildContext context, {
  required WithdrawalModel withdrawal,
  bool showFullAccountNumber = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _PayoutReceiptSheet(
      withdrawal: withdrawal,
      showFullAccountNumber: showFullAccountNumber,
    ),
  );
}

class _PayoutReceiptSheet extends StatelessWidget {
  final WithdrawalModel withdrawal;
  final bool showFullAccountNumber;

  const _PayoutReceiptSheet({
    required this.withdrawal,
    required this.showFullAccountNumber,
  });

  String _formatDate(DateTime date) {
    final wib = WibDateUtils.toWib(date);
    try {
      return '${DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(wib)} WIB';
    } catch (_) {
      return '${DateFormat('dd MMM yyyy, HH:mm').format(wib)} WIB';
    }
  }

  String _providerLabel(String provider) {
    switch (provider.toUpperCase()) {
      case 'SANDBOX':
        return 'SeaWard Sandbox Gateway';
      case 'MANUAL':
        return 'Transfer Manual Admin';
      case 'XENDIT':
        return 'Xendit Disbursement';
      case 'MIDTRANS_IRIS':
        return 'Midtrans Iris';
      case 'FLIP':
        return 'Flip for Business';
      default:
        return provider;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = PayoutChannelStyle.of(
      withdrawal.method,
      bankName: withdrawal.bankName,
    );
    final idrFmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final numFmt = NumberFormat.decimalPattern('id_ID');
    final paidTime = withdrawal.paidAt ?? withdrawal.createdAt;
    final refCode = withdrawal.paymentReference ?? 'SWD-${withdrawal.id}';
    final accountToDisplay = showFullAccountNumber
        ? withdrawal.accountNumber
        : withdrawal.maskedAccountNumber;
    final isSandbox = withdrawal.payoutProvider.toUpperCase() == 'SANDBOX';

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 24, 12, 12),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag Handle
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 16),

              // Header Bukti Transfer
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  color: AppColors.secondary,
                  size: 38,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Transfer Dana Berhasil',
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatDate(paidTime),
                style: AppTextStyles.caption.copyWith(
                  color: isDark
                      ? AppColors.onSurfaceVariantDark
                      : AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),

              // Badge transparan Sandbox / Provider
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (isSandbox ? style.brandColor : AppColors.secondary)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: (isSandbox ? style.brandColor : AppColors.secondary)
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSandbox ? Icons.science_rounded : Icons.shield_outlined,
                      size: 14,
                      color: isSandbox ? style.brandColor : AppColors.secondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isSandbox
                          ? 'SIMULASI GATEWAY (SANDBOX DEMO)'
                          : _providerLabel(withdrawal.payoutProvider),
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color:
                            isSandbox ? style.brandColor : AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Nominal Besar + Tujuan Brand Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      style.brandColor,
                      style.brandColor.withValues(alpha: 0.82),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Text(
                      'Total Dana Diterima',
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      idrFmt.format(withdrawal.amountRupiah),
                      style: AppTextStyles.displaySmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(style.icon, size: 14, color: Colors.white),
                          const SizedBox(width: 6),
                          Text(
                            '${style.displayName} • -${numFmt.format(withdrawal.pointsUsed)} Poin SeaWard',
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
              ),

              const SizedBox(height: 18),
              _buildDottedDivider(isDark),
              const SizedBox(height: 14),

              // Rincian Struk
              _buildRow(
                'ID Penarikan',
                '#WD-${withdrawal.id.toString().padLeft(4, '0')}',
                isDark,
              ),
              _buildRow('Status Transaksi', 'LUNAS / BERHASIL', isDark,
                  valueColor: AppColors.secondary),
              _buildRow('Tujuan Pencairan', style.displayName, isDark),
              _buildRow('Nomor Tujuan', accountToDisplay, isDark,
                  isMonospace: true),
              _buildRow('Nama Penerima', withdrawal.accountHolderName, isDark),
              _buildRow(
                'Kurs Konversi',
                '1 Poin = ${idrFmt.format(withdrawal.exchangeRateSnapshot)}',
                isDark,
              ),
              _buildRow('Biaya Admin', 'Rp 0 (Gratis)', isDark,
                  valueColor: AppColors.secondary),
              _buildRow(
                'Kanal Proses',
                _providerLabel(withdrawal.payoutProvider),
                isDark,
              ),
              if (withdrawal.processedByAdminName != null &&
                  withdrawal.processedByAdminName!.trim().isNotEmpty)
                _buildRow(
                  'Diverifikasi Oleh',
                  withdrawal.processedByAdminName!,
                  isDark,
                ),

              const SizedBox(height: 10),

              // Kotak Kode Referensi + Copy
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFFF3F8FD),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark
                        ? AppColors.glassBorderDark
                        : const Color(0xFFD6E4F0),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nomor Referensi Gateway',
                            style: AppTextStyles.caption.copyWith(fontSize: 11),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            refCode,
                            style: AppTextStyles.labelLarge.copyWith(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      tooltip: 'Salin Kode Referensi',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: refCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Kode referensi $refCode disalin.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              if (isSandbox) ...[
                const SizedBox(height: 10),
                Text(
                  'Catatan: Transaksi ini diproses menggunakan SeaWard Sandbox Gateway untuk simulasi & pengujian end-to-end tanpa perpindahan dana sungguhan.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.onSurfaceVariantDark
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ],

              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(
                            text:
                                'Bukti Transfer SeaWard #WD-${withdrawal.id}\n'
                                'Nominal: ${idrFmt.format(withdrawal.amountRupiah)} (${withdrawal.pointsUsed} Poin)\n'
                                'Tujuan: ${style.displayName} ($accountToDisplay a.n. ${withdrawal.accountHolderName})\n'
                                'Ref: $refCode\n'
                                'Status: BERHASIL',
                          ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Ringkasan struk berhasil disalin.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.share_rounded, size: 18),
                      label: const Text('Salin Struk'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Selesai'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDottedDivider(bool isDark) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / 10).floor().clamp(8, 60);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(
              width: 5,
              height: 1.5,
              color: isDark
                  ? Colors.white.withValues(alpha: 0.16)
                  : const Color(0xFFCBD9E6),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRow(
    String label,
    String value,
    bool isDark, {
    Color? valueColor,
    bool isMonospace = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: isDark
                    ? AppColors.onSurfaceVariantDark
                    : AppColors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w800,
                fontFamily: isMonospace ? 'monospace' : null,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
