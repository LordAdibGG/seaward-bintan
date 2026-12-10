import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/data/models/point_and_withdrawal_models.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/viewmodels/points_admin_viewmodel.dart';

class AdminUserDetailScreen extends ConsumerStatefulWidget {
  final int mysqlUserId;

  const AdminUserDetailScreen({
    super.key,
    required this.mysqlUserId,
  });

  @override
  ConsumerState<AdminUserDetailScreen> createState() =>
      _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends ConsumerState<AdminUserDetailScreen> {
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  UserModel? _user;
  List<PointTransactionModel> _transactions = const [];
  PaginationMeta _pagination = const PaginationMeta();

  @override
  void initState() {
    super.initState();
    _loadDetail(page: 1);
  }

  Future<void> _loadDetail({int page = 1}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final repo = ref.read(pointsAdminRepositoryProvider);
      final res = await repo.getAdminUserDetail(
        widget.mysqlUserId,
        page: page,
        limit: 20,
      );
      if (!mounted) return;
      setState(() {
        _user = res.user;
        _transactions = res.transactions;
        _pagination = res.pagination;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = formatCleanError(e);
        _isLoading = false;
      });
    }
  }

  Future<void> _showAdjustPointsDialog({required bool isAdding}) async {
    final user = _user;
    if (user == null) return;

    final amountCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    int? rawAmount;
    String reasonText = '';

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(isAdding ? 'Tambah Poin Pengguna' : 'Kurangi Poin Pengguna'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Target: ${user.nama} (${user.email})\nSaldo saat ini: ${user.points} Poin',
                    style: AppTextStyles.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isAdding
                          ? 'Jumlah Poin Ditambahkan *'
                          : 'Jumlah Poin Dikurangi *',
                      hintText: 'Contoh: 50',
                      prefixIcon: Icon(
                        isAdding
                            ? Icons.add_circle_outline_rounded
                            : Icons.remove_circle_outline_rounded,
                      ),
                    ),
                    validator: (val) {
                      final parsed = int.tryParse((val ?? '').trim());
                      if (parsed == null || parsed <= 0) {
                        return 'Masukkan bilangan bulat positif (> 0).';
                      }
                      if (!isAdding && parsed > user.points) {
                        return 'Melebihi saldo user saat ini (${user.points} poin).';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: reasonCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Alasan Perubahan Poin (Wajib) *',
                      hintText:
                          'Contoh: Bonus verifikasi laporan penyu sisik / Koreksi poin',
                      prefixIcon: Icon(Icons.description_outlined),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().length < 5) {
                        return 'Alasan wajib diisi minimal 5 karakter.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: isAdding ? AppColors.secondary : AppColors.error,
              ),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(ctx, true);
                }
              },
              child: Text(isAdding ? 'Tambahkan Poin' : 'Kurangi Poin'),
            ),
          ],
        ),
      );

      if (confirmed != true || !mounted) return;
      rawAmount = int.parse(amountCtrl.text.trim());
      reasonText = reasonCtrl.text.trim();
    } finally {
      amountCtrl.dispose();
      reasonCtrl.dispose();
    }

    final signedAmount = isAdding ? rawAmount : -rawAmount;

    setState(() => _isSubmitting = true);
    try {
      await ref.read(pointsAdminRepositoryProvider).adjustUserPoints(
            mysqlUserId: widget.mysqlUserId,
            amount: signedAmount,
            reason: reasonText,
          );
      if (!mounted) return;
      ref.invalidate(adminStatsProvider);
      ref.invalidate(currentUserProfileProvider);
      await _loadDetail(page: 1);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAdding
                  ? 'Berhasil menambahkan +$rawAmount poin ke ${user.nama}.'
                  : 'Berhasil mengurangi $rawAmount poin dari ${user.nama}.',
            ),
            backgroundColor: AppColors.secondary,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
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

  Future<void> _toggleAccountStatus() async {
    final user = _user;
    if (user == null) return;

    final nextStatus = user.isActive ? 'nonaktif' : 'aktif';
    setState(() => _isSubmitting = true);
    try {
      await ref.read(pointsAdminRepositoryProvider).updateUserAccountStatus(
            mysqlUserId: widget.mysqlUserId,
            statusAkun: nextStatus,
          );
      await _loadDetail(page: _pagination.page);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status akun ${user.nama} diubah menjadi $nextStatus.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final numFmt = NumberFormat.decimalPattern('id_ID');
    final dateFmt = DateFormat('dd MMM yyyy, HH:mm');

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Detail User & Riwayat Poin'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _loadDetail(page: _pagination.page),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_errorMessage!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => _loadDetail(page: 1),
                            child: const Text('Muat Ulang'),
                          ),
                        ],
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.pagePaddingH,
                      18,
                      AppSpacing.pagePaddingH,
                      bottomPadding + 48,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ====================================================
                        // 1. KARTU PROFIL & SALDO POIN USER
                        // ====================================================
                        Container(
                          width: double.infinity,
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
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 26,
                                    backgroundColor: AppColors.primary,
                                    backgroundImage: (_user!.foto != null &&
                                            _user!.foto!.isNotEmpty)
                                        ? CachedNetworkImageProvider(_user!.foto!)
                                        : null,
                                    onBackgroundImageError:
                                        (_user!.foto != null &&
                                                _user!.foto!.isNotEmpty)
                                            ? (_, __) {}
                                            : null,
                                    child: (_user!.foto != null &&
                                            _user!.foto!.isNotEmpty)
                                        ? null
                                        : Text(
                                            _user!.nama.isNotEmpty
                                                ? _user!.nama[0].toUpperCase()
                                                : 'U',
                                            style: AppTextStyles.titleLarge
                                                .copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _user!.nama,
                                          style:
                                              AppTextStyles.titleMedium.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          _user!.email,
                                          style: AppTextStyles.bodySmall,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'ID MySQL: #${_user!.mysqlId} • Role: ${_user!.isAdmin ? 'Admin' : 'User'} • Provider: ${_user!.authProviders.join(', ')}',
                                          style: AppTextStyles.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 14),
                                child: Divider(height: 1),
                              ),

                              // Banner Saldo Poin
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppColors.primaryDark,
                                      AppColors.primary,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Saldo Poin Saat Ini',
                                          style: AppTextStyles.caption.copyWith(
                                            color: Colors.white70,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${numFmt.format(_user!.points)} Poin',
                                          style: AppTextStyles.headlineMedium
                                              .copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (!_user!.isAdmin)
                                      OutlinedButton(
                                        onPressed: _isSubmitting
                                            ? null
                                            : _toggleAccountStatus,
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.white,
                                          side: const BorderSide(
                                            color: Colors.white54,
                                          ),
                                        ),
                                        child: Text(
                                          _user!.isActive
                                              ? 'Nonaktifkan Akun'
                                              : 'Aktifkan Akun',
                                        ),
                                      ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 14),

                              // Tombol Tambah / Kurangi Poin Manual
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: _isSubmitting
                                          ? null
                                          : () => _showAdjustPointsDialog(
                                                isAdding: true,
                                              ),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.secondary,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                      ),
                                      icon: const Icon(Icons.add_rounded),
                                      label: const Text('Tambah Poin'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _isSubmitting ||
                                              _user!.points <= 0
                                          ? null
                                          : () => _showAdjustPointsDialog(
                                                isAdding: false,
                                              ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.error,
                                        side: const BorderSide(
                                          color: AppColors.error,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                      ),
                                      icon: const Icon(Icons.remove_rounded),
                                      label: const Text('Kurangi Poin'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 22),

                        // ====================================================
                        // 2. RIWAYAT TRANSAKSI POIN (APPEND-ONLY LEDGER)
                        // ====================================================
                        Text(
                          'Riwayat Mutasi Poin (Append-Only Ledger)',
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Seluruh transaksi bersifat permanen dan tidak dapat diedit/dihapus demi keakuratan audit.',
                          style: AppTextStyles.caption,
                        ),
                        const SizedBox(height: 12),

                        if (_transactions.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.surfaceDark
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Center(
                              child: Text(
                                'Belum ada riwayat transaksi poin untuk pengguna ini.',
                              ),
                            ),
                          )
                        else
                          ..._transactions.map((tx) {
                            final isPos = tx.isPositive;
                            final color =
                                isPos ? AppColors.secondary : AppColors.error;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.surfaceDark
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isDark
                                      ? AppColors.glassBorderDark
                                      : const Color(0xFFE2ECF5),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      isPos
                                          ? Icons.trending_up_rounded
                                          : Icons.trending_down_rounded,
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
                                          style:
                                              AppTextStyles.labelLarge.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          tx.reason,
                                          style: AppTextStyles.bodySmall,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${dateFmt.format(tx.createdAt)}'
                                          '${tx.adminName != null ? ' • Oleh Admin: ${tx.adminName}' : ''}',
                                          style: AppTextStyles.caption.copyWith(
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${isPos ? '+' : ''}${numFmt.format(tx.amount)}',
                                        style:
                                            AppTextStyles.titleSmall.copyWith(
                                          color: color,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Saldo: ${numFmt.format(tx.balanceAfter)}',
                                        style: AppTextStyles.caption.copyWith(
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }),

                        if (_pagination.totalPages > 1)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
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
                                  onPressed: _pagination.hasPrev
                                      ? () => _loadDetail(
                                            page: _pagination.page - 1,
                                          )
                                      : null,
                                  child: const Text('Sebelumnya'),
                                ),
                                Expanded(
                                  child: Text(
                                    'Hal ${_pagination.page}/${_pagination.totalPages}',
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.caption,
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
                                  onPressed: _pagination.hasNext
                                      ? () => _loadDetail(
                                            page: _pagination.page + 1,
                                          )
                                      : null,
                                  child: const Text('Berikutnya'),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
      ),
    );
  }
}
