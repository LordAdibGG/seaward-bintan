import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/viewmodels/points_admin_viewmodel.dart';

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  final _searchController = TextEditingController();
  bool _isSyncingFirebase = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applySearch() {
    ref.read(adminUsersNotifierProvider.notifier).loadUsers(
          page: 1,
          search: _searchController.text.trim(),
        );
  }

  Future<void> _syncFirebaseUsers() async {
    if (_isSyncingFirebase) return;
    setState(() => _isSyncingFirebase = true);

    List<UserModel> firestoreUsers = const [];
    bool firestorePermissionDenied = false;

    try {
      firestoreUsers = await ref
          .read(firestoreServiceProvider)
          .getAllUsersStream()
          .first
          .timeout(const Duration(seconds: 6));
    } catch (e) {
      if (e.toString().toLowerCase().contains('permission')) {
        firestorePermissionDenied = true;
      }
    }

    try {
      final result = await ref
          .read(pointsAdminRepositoryProvider)
          .syncUsersFromFirebase(firestoreUsers: firestoreUsers);

      if (!mounted) return;
      await ref.read(adminUsersNotifierProvider.notifier).loadUsers(page: 1);
      if (!mounted) return;
      ref.invalidate(adminStatsProvider);

      if (result.totalProcessed > 0) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Sinkronisasi selesai! ${result.insertedCount} user baru ditambahkan, '
                '${result.updatedCount} diperbarui (Total: ${result.totalUsersInMysql} user).',
              ),
              backgroundColor: AppColors.success,
            ),
          );
      } else if (!result.hasServiceAccount && !kReleaseMode) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Konfigurasi Admin SDK Belum Lengkap'),
            content: Text(
              firestorePermissionDenied
                  ? 'Akses baca koleksi Pengguna di Firestore terbatas dan Firebase Admin SDK pada server backend belum dikonfigurasi dengan Service Account.'
                  : 'Belum ditemukan dokumen user baru dan Service Account pada backend belum aktif.',
              style: AppTextStyles.bodySmall,
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Semua akun Firebase sudah tersinkron (Total: ${result.totalUsersInMysql} user).',
              ),
            ),
          );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal menyinkronkan user: ${formatCleanError(e)}'),
            backgroundColor: AppColors.error,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isSyncingFirebase = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminUsersNotifierProvider);
    final notifier = ref.read(adminUsersNotifierProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final numFmt = NumberFormat.decimalPattern('id_ID');

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Kelola Pengguna & Poin'),
        actions: [
          IconButton(
            icon: _isSyncingFirebase
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_sync_rounded),
            tooltip: 'Tarik & Sinkronkan User dari Firebase',
            onPressed: _isSyncingFirebase ? null : _syncFirebaseUsers,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat Ulang',
            onPressed: () => notifier.loadUsers(),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          children: [
            // Search & Filter Bar
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pagePaddingH,
                14,
                AppSpacing.pagePaddingH,
                10,
              ),
              color: isDark ? AppColors.surfaceDark : AppColors.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _applySearch(),
                    decoration: InputDecoration(
                      hintText: 'Cari nama atau email pengguna...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_searchController.text.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                _applySearch();
                                setState(() {});
                              },
                            ),
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              color: AppColors.primary,
                            ),
                            tooltip: 'Cari',
                            onPressed: _applySearch,
                          ),
                        ],
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 10),

                  // Filter Chips (Role & Status)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip(
                          label: 'Semua Role',
                          selected: state.roleFilter == 'all',
                          onSelected: () =>
                              notifier.loadUsers(page: 1, roleFilter: 'all'),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: 'User Biasa',
                          selected: state.roleFilter == 'user',
                          onSelected: () =>
                              notifier.loadUsers(page: 1, roleFilter: 'user'),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: 'Admin',
                          selected: state.roleFilter == 'admin',
                          onSelected: () =>
                              notifier.loadUsers(page: 1, roleFilter: 'admin'),
                        ),
                        const SizedBox(width: 12),
                        _buildFilterChip(
                          label: state.statusFilter == 'nonaktif'
                              ? 'Hanya Nonaktif'
                              : 'Filter Nonaktif',
                          selected: state.statusFilter == 'nonaktif',
                          onSelected: () => notifier.loadUsers(
                            page: 1,
                            statusFilter: state.statusFilter == 'nonaktif'
                                ? 'all'
                                : 'nonaktif',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // List Content
            Expanded(
              child: state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : state.errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  size: 42,
                                  color: AppColors.error,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  state.errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.bodyMedium,
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: () => notifier.loadUsers(),
                                  child: const Text('Coba Lagi'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : state.users.isEmpty
                          ? const Center(
                              child: Text('Tidak ada pengguna yang cocok.'),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(
                                AppSpacing.pagePaddingH,
                              ),
                              itemCount: state.users.length,
                              itemBuilder: (context, index) {
                                final u = state.users[index];
                                final isActive = u.isActive;
                                final initial = u.nama.isNotEmpty
                                    ? u.nama[0].toUpperCase()
                                    : 'U';

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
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
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    onTap: u.mysqlId == null
                                        ? null
                                        : () async {
                                            await context.push(
                                              '/admin/users/${u.mysqlId}',
                                            );
                                            if (!mounted) return;
                                            notifier.loadUsers();
                                            ref.invalidate(adminStatsProvider);
                                          },
                                    leading: CircleAvatar(
                                      radius: 22,
                                      backgroundColor: isActive
                                          ? AppColors.primary.withValues(alpha: 0.14)
                                          : AppColors.error.withValues(alpha: 0.14),
                                      backgroundImage: (u.foto != null &&
                                              u.foto!.isNotEmpty)
                                          ? CachedNetworkImageProvider(u.foto!)
                                          : null,
                                      onBackgroundImageError:
                                          (u.foto != null && u.foto!.isNotEmpty)
                                              ? (_, __) {}
                                              : null,
                                      child: (u.foto != null && u.foto!.isNotEmpty)
                                          ? null
                                          : Text(
                                              initial,
                                              style: AppTextStyles.titleSmall
                                                  .copyWith(
                                                color: isActive
                                                    ? AppColors.primary
                                                    : AppColors.error,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                    ),
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            u.nama,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style:
                                                AppTextStyles.titleSmall.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (u.isAdmin)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.secondary
                                                  .withValues(alpha: 0.16),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              'ADMIN',
                                              style: AppTextStyles.caption.copyWith(
                                                fontSize: 10,
                                                color: AppColors.secondary,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    subtitle: Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            u.email,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTextStyles.caption,
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: isActive
                                                      ? AppColors.success
                                                          .withValues(alpha: 0.12)
                                                      : AppColors.error
                                                          .withValues(alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  isActive ? 'Aktif' : 'Nonaktif',
                                                  style: AppTextStyles.caption
                                                      .copyWith(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: isActive
                                                        ? AppColors.success
                                                        : AppColors.error,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              if (u.hasGoogleLinked)
                                                Text(
                                                  '• Google',
                                                  style: AppTextStyles.caption
                                                      .copyWith(
                                                    fontSize: 11,
                                                    color: AppColors.primary,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    trailing: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${numFmt.format(u.points)} Poin',
                                          style: AppTextStyles.titleSmall.copyWith(
                                            color: isDark
                                                ? AppColors.secondaryLight
                                                : AppColors.primaryDark,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Detail >',
                                          style: AppTextStyles.caption.copyWith(
                                            fontSize: 11,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
            ),

            // Pagination Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surface,
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? AppColors.glassBorderDark
                        : const Color(0xFFE2ECF5),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Total ${state.pagination.total} user • Hal ${state.pagination.page}/${state.pagination.totalPages}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      minimumSize: const Size(0, 42),
                    ),
                    onPressed: state.pagination.hasPrev && !state.isLoading
                        ? () => notifier.loadUsers(
                              page: state.pagination.page - 1,
                            )
                        : null,
                    child: const Text('Sebelumnya'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      minimumSize: const Size(0, 42),
                    ),
                    onPressed: state.pagination.hasNext && !state.isLoading
                        ? () => notifier.loadUsers(
                              page: state.pagination.page + 1,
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
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppColors.primary.withValues(alpha: 0.16),
      labelStyle: AppTextStyles.caption.copyWith(
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        color: selected ? AppColors.primary : null,
      ),
    );
  }
}
