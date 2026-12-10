import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/data/models/point_and_withdrawal_models.dart';
import 'package:seaward/presentation/widgets/payout_receipt_sheet.dart';
import 'package:seaward/viewmodels/points_admin_viewmodel.dart';

class WithdrawalHistoryScreen extends ConsumerStatefulWidget {
  const WithdrawalHistoryScreen({super.key});

  @override
  ConsumerState<WithdrawalHistoryScreen> createState() =>
      _WithdrawalHistoryScreenState();
}

class _WithdrawalHistoryScreenState
    extends ConsumerState<WithdrawalHistoryScreen> {
  // State Tab 1: Penarikan
  bool _loadingWd = true;
  String? _errorWd;
  String _statusFilter = 'all';
  List<WithdrawalModel> _withdrawals = const [];
  PaginationMeta _wdPage = const PaginationMeta();

  // State Tab 2: Mutasi Poin
  bool _loadingTx = true;
  String? _errorTx;
  List<PointTransactionModel> _transactions = const [];
  PaginationMeta _txPage = const PaginationMeta();

  @override
  void initState() {
    super.initState();
    _loadWithdrawals(page: 1);
    _loadPointHistory(page: 1);
  }

  Future<void> _loadWithdrawals({int page = 1, String? status}) async {
    final nextStatus = status ?? _statusFilter;
    setState(() {
      _loadingWd = true;
      _errorWd = null;
      _statusFilter = nextStatus;
    });
    try {
      final res = await ref.read(pointsAdminRepositoryProvider).getMyWithdrawals(
            status: nextStatus,
            page: page,
            limit: 15,
          );
      if (!mounted) return;
      setState(() {
        _withdrawals = res.items;
        _wdPage = res.pagination;
        _loadingWd = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorWd = formatCleanError(e);
        _loadingWd = false;
      });
    }
  }

  Future<void> _loadPointHistory({int page = 1}) async {
    setState(() {
      _loadingTx = true;
      _errorTx = null;
    });
    try {
      final res = await ref.read(pointsAdminRepositoryProvider).getMyPointHistory(
            page: page,
            limit: 20,
          );
      if (!mounted) return;
      setState(() {
        _transactions = res.items;
        _txPage = res.pagination;
        _loadingTx = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorTx = formatCleanError(e);
        _loadingTx = false;
      });
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pending':
        return AppColors.warning;
      case 'approved':
        return AppColors.primary;
      case 'paid':
        return AppColors.secondary;
      case 'rejected':
        return AppColors.error;
      default:
        return Colors.grey;
    }
  }

  Widget _buildStatusTimeline(WithdrawalModel wd, bool isDark) {
    if (wd.status == 'rejected') {
      return const SizedBox.shrink();
    }

    final currentStep = wd.status == 'paid'
        ? 2
        : wd.status == 'approved'
            ? 1
            : 0;
    const labels = ['Diajukan', 'Disetujui', 'Dana Masuk'];

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: List.generate(labels.length * 2 - 1, (idx) {
          if (idx.isOdd) {
            final lineIndex = idx ~/ 2;
            final completed = currentStep > lineIndex;
            return Expanded(
              child: Container(
                height: 2.5,
                margin: const EdgeInsets.only(bottom: 16),
                color: completed
                    ? AppColors.secondary
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.14)
                        : const Color(0xFFDCE7F2)),
              ),
            );
          }

          final stepIndex = idx ~/ 2;
          final reached = currentStep >= stepIndex;
          final isCurrent = currentStep == stepIndex;
          final dotColor = reached
              ? (stepIndex == 2 ? AppColors.secondary : AppColors.primary)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.22)
                  : const Color(0xFFCBD9E6));

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: reached ? dotColor : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: dotColor,
                    width: isCurrent ? 2.5 : 1.5,
                  ),
                ),
                child: Icon(
                  reached ? Icons.check_rounded : Icons.circle,
                  size: reached ? 13 : 6,
                  color: reached ? Colors.white : dotColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                labels[stepIndex],
                style: AppTextStyles.caption.copyWith(
                  fontSize: 10.5,
                  fontWeight: reached ? FontWeight.w800 : FontWeight.w500,
                  color: reached
                      ? (stepIndex == 2
                          ? AppColors.secondary
                          : (isDark ? Colors.white : AppColors.primaryDark))
                      : (isDark
                          ? AppColors.onSurfaceVariantDark
                          : AppColors.onSurfaceVariant),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final idrFmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final numFmt = NumberFormat.decimalPattern('id_ID');
    final dateFmt = DateFormat('dd MMM yyyy, HH:mm');

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor:
            isDark ? AppColors.backgroundDark : AppColors.background,
        appBar: AppBar(
          title: const Text('Riwayat Penarikan & Poin'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () {
                _loadWithdrawals(page: 1);
                _loadPointHistory(page: 1);
              },
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Status Penarikan'),
              Tab(text: 'Mutasi Poin'),
            ],
          ),
        ),
        body: SafeArea(
          top: false,
          bottom: true,
          child: TabBarView(
            children: [
              // ==============================================================
              // TAB 1: RIWAYAT PENARIKAN (NOMOR REKENING OTOMATIS DI-MASK)
              // ==============================================================
              Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.pagePaddingH,
                      vertical: 10,
                    ),
                    color: isDark ? AppColors.surfaceDark : AppColors.surface,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final item in const [
                            ('all', 'Semua'),
                            ('pending', 'Pending'),
                            ('approved', 'Disetujui'),
                            ('paid', 'Sudah Dibayar'),
                            ('rejected', 'Ditolak'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(item.$2),
                                selected: _statusFilter == item.$1,
                                onSelected: (_) => _loadWithdrawals(
                                  page: 1,
                                  status: item.$1,
                                ),
                                selectedColor:
                                    AppColors.primary.withValues(alpha: 0.16),
                                labelStyle: AppTextStyles.caption.copyWith(
                                  fontWeight: _statusFilter == item.$1
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: _statusFilter == item.$1
                                      ? AppColors.primary
                                      : null,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: _loadingWd
                        ? const Center(child: CircularProgressIndicator())
                        : _errorWd != null
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(_errorWd!, textAlign: TextAlign.center),
                                      const SizedBox(height: 12),
                                      FilledButton(
                                        onPressed: () =>
                                            _loadWithdrawals(page: 1),
                                        child: const Text('Coba Lagi'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : _withdrawals.isEmpty
                                ? const Center(
                                    child: Text(
                                      'Belum ada riwayat pengajuan penarikan.',
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.pagePaddingH,
                                    ),
                                    itemCount: _withdrawals.length,
                                    itemBuilder: (context, index) {
                                      final wd = _withdrawals[index];
                                      final color = _statusColor(wd.status);

                                      return Container(
                                        margin:
                                            const EdgeInsets.only(bottom: 12),
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? AppColors.surfaceDark
                                              : AppColors.surface,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                            color: isDark
                                                ? AppColors.glassBorderDark
                                                : const Color(0xFFE2ECF5),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  'Penarikan #${wd.id}',
                                                  style: AppTextStyles.labelLarge
                                                      .copyWith(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: color.withValues(
                                                      alpha: 0.14,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      999,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    wd.statusLabel,
                                                    style: AppTextStyles.caption
                                                        .copyWith(
                                                      color: color,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  idrFmt.format(wd.amountRupiah),
                                                  style: AppTextStyles
                                                      .headlineSmall
                                                      .copyWith(
                                                    fontWeight: FontWeight.w900,
                                                    color: isDark
                                                        ? AppColors
                                                            .secondaryLight
                                                        : AppColors.primaryDark,
                                                  ),
                                                ),
                                                Text(
                                                  '-${numFmt.format(wd.pointsUsed)} Poin',
                                                  style: AppTextStyles.titleSmall
                                                      .copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),

                                            // Nomor tujuan ter-mask demi keamanan privasi di sisi user
                                            Text(
                                              '${wd.displayMethod} • ${wd.maskedAccountNumber} (a.n. ${wd.accountHolderName})',
                                              style: AppTextStyles.bodySmall
                                                  .copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Diajukan: ${dateFmt.format(wd.createdAt)}',
                                              style: AppTextStyles.caption,
                                            ),

                                            _buildStatusTimeline(wd, isDark),

                                            if (wd.status == 'paid') ...[
                                              const SizedBox(height: 12),
                                              Container(
                                                width: double.infinity,
                                                padding:
                                                    const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: AppColors.secondary
                                                      .withValues(alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.verified_rounded,
                                                      size: 16,
                                                      color: AppColors.secondary,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Text(
                                                        'Dana telah ditransfer • Ref: ${wd.paymentReference ?? '-'}',
                                                        style: AppTextStyles
                                                            .caption
                                                            .copyWith(
                                                          color: AppColors
                                                              .secondary,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 10),
                                              SizedBox(
                                                width: double.infinity,
                                                child: OutlinedButton.icon(
                                                  onPressed: () =>
                                                      showPayoutReceiptSheet(
                                                    context,
                                                    withdrawal: wd,
                                                    showFullAccountNumber:
                                                        false,
                                                  ),
                                                  icon: const Icon(
                                                    Icons.receipt_long_rounded,
                                                    size: 18,
                                                  ),
                                                  label: const Text(
                                                    'Lihat Struk Bukti Transfer',
                                                  ),
                                                ),
                                              ),
                                            ],

                                            if (wd.status == 'rejected') ...[
                                              const SizedBox(height: 10),
                                              Container(
                                                width: double.infinity,
                                                padding:
                                                    const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: AppColors.error
                                                      .withValues(alpha: 0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  'Alasan ditolak: ${wd.rejectionReason ?? '-'}\n'
                                                  'Saldo +${wd.pointsUsed} poin telah dikembalikan otomatis ke akun Anda.',
                                                  style: AppTextStyles.caption
                                                      .copyWith(
                                                    color: AppColors.error,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                  ),
                  if (_wdPage.totalPages > 1)
                    _buildPaginationFooter(
                      meta: _wdPage,
                      onPrev: () => _loadWithdrawals(page: _wdPage.page - 1),
                      onNext: () => _loadWithdrawals(page: _wdPage.page + 1),
                      isDark: isDark,
                    ),
                ],
              ),

              // ==============================================================
              // TAB 2: RIWAYAT MUTASI POIN USER
              // ==============================================================
              Column(
                children: [
                  Expanded(
                    child: _loadingTx
                        ? const Center(child: CircularProgressIndicator())
                        : _errorTx != null
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(_errorTx!, textAlign: TextAlign.center),
                                      const SizedBox(height: 12),
                                      FilledButton(
                                        onPressed: () =>
                                            _loadPointHistory(page: 1),
                                        child: const Text('Coba Lagi'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : _transactions.isEmpty
                                ? const Center(
                                    child: Text(
                                      'Belum ada riwayat perolehan atau penukaran poin.',
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.pagePaddingH,
                                    ),
                                    itemCount: _transactions.length,
                                    itemBuilder: (context, index) {
                                      final tx = _transactions[index];
                                      final isPos = tx.isPositive;
                                      final color = isPos
                                          ? AppColors.secondary
                                          : AppColors.error;

                                      return Container(
                                        margin:
                                            const EdgeInsets.only(bottom: 10),
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? AppColors.surfaceDark
                                              : AppColors.surface,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: isDark
                                                ? AppColors.glassBorderDark
                                                : const Color(0xFFE2ECF5),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: color.withValues(
                                                  alpha: 0.12,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Icon(
                                                isPos
                                                    ? Icons.add_rounded
                                                    : Icons.remove_rounded,
                                                color: color,
                                                size: 20,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    tx.typeLabel,
                                                    style: AppTextStyles
                                                        .labelLarge
                                                        .copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    tx.reason,
                                                    style:
                                                        AppTextStyles.bodySmall,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    dateFmt.format(tx.createdAt),
                                                    style:
                                                        AppTextStyles.caption,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [
                                                Text(
                                                  '${isPos ? '+' : ''}${numFmt.format(tx.amount)}',
                                                  style: AppTextStyles.titleSmall
                                                      .copyWith(
                                                    color: color,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                                Text(
                                                  'Saldo: ${numFmt.format(tx.balanceAfter)}',
                                                  style: AppTextStyles.caption,
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                  ),
                  if (_txPage.totalPages > 1)
                    _buildPaginationFooter(
                      meta: _txPage,
                      onPrev: () => _loadPointHistory(page: _txPage.page - 1),
                      onNext: () => _loadPointHistory(page: _txPage.page + 1),
                      isDark: isDark,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaginationFooter({
    required PaginationMeta meta,
    required VoidCallback onPrev,
    required VoidCallback onNext,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: isDark ? AppColors.surfaceDark : AppColors.surface,
      child: Row(
        children: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              minimumSize: const Size(0, 42),
            ),
            onPressed: meta.hasPrev ? onPrev : null,
            child: const Text('Sebelumnya'),
          ),
          Expanded(
            child: Text(
              'Hal ${meta.page}/${meta.totalPages}',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              minimumSize: const Size(0, 42),
            ),
            onPressed: meta.hasNext ? onNext : null,
            child: const Text('Berikutnya'),
          ),
        ],
      ),
    );
  }
}
