import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/core/utils/validators.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/presentation/widgets/google_auth_button.dart';
import 'package:seaward/viewmodels/auth_viewmodel.dart';
import 'package:seaward/viewmodels/points_admin_viewmodel.dart';
import 'package:seaward/viewmodels/profile_viewmodel.dart';
import 'package:seaward/viewmodels/report_history_viewmodel.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _openRedeemPoints(BuildContext context, WidgetRef ref) async {
    if (GoRouter.of(context).state.matchedLocation == '/redeem-points') return;
    await context.push('/redeem-points');
    if (!context.mounted) return;
    ref.invalidate(currentUserProfileProvider);
    ref.invalidate(userPointSummaryProvider);
  }

  Future<void> _showEditProfileDialog(
    BuildContext context,
    WidgetRef ref,
    UserModel user,
  ) async {
    final nameController = TextEditingController(text: user.nama);
    final phoneController = TextEditingController(text: user.nomorTelepon ?? '');
    String background = AppConstants.userBackgrounds.containsKey(user.latarBelakang)
        ? user.latarBelakang
        : 'umum';
    final formKey = GlobalKey<FormState>();

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (dialogCtx, setState) => AlertDialog(
            title: const Text('Ubah Profil'),
            content: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                      validator: Validators.validateName,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneController,
                      decoration: const InputDecoration(labelText: 'Nomor Telepon'),
                      validator: Validators.validatePhone,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: background,
                      decoration: const InputDecoration(labelText: 'Latar Belakang'),
                      items: AppConstants.userBackgrounds.entries
                          .map((e) => DropdownMenuItem(
                                value: e.key,
                                child: Text(e.value, overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => background = val);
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
                onPressed: () {
                  if (formKey.currentState!.validate()) {
                    Navigator.pop(ctx, true);
                  }
                },
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      );

      if (confirmed != true || !context.mounted) return;
      final newName = nameController.text.trim();
      final newPhone = phoneController.text.trim();

      await ref.read(profileViewModelProvider.notifier).updateProfile(
            name: newName,
            phone: newPhone.isNotEmpty ? newPhone : null,
            background: background,
          );
      if (!context.mounted) return;
      final err = ref.read(profileViewModelProvider).errorMessage;
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.error),
        );
        return;
      }
      ref.invalidate(currentUserProfileProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui.'),
          backgroundColor: AppColors.secondary,
        ),
      );
    } finally {
      nameController.dispose();
      phoneController.dispose();
    }
  }

  Future<void> _showDeleteAccountDialog(
    BuildContext context,
    WidgetRef ref,
    UserModel user,
  ) async {
    final passwordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final requiresPassword = user.hasPasswordLinked;

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hapus Akun Pengguna'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PERINGATAN PENGHAPUSAN AKUN:\n\n'
                    '• Data profil, token notifikasi, favorit, riwayat kuis, dan draf akan dihapus permanen.\n'
                    '• Laporan berstatus Draf, Menunggu, dan Ditolak akan dihapus beserta fotonya.\n'
                    '• Laporan TERVERIFIKASI akan TETAP DISIMPAN untuk data sains konservasi laut dengan melepas identitas Anda (ANONIMISASI).\n\n'
                    '${requiresPassword ? 'Masukkan kata sandi Anda untuk mengonfirmasi:' : 'Anda akan diminta memilih ulang akun Google Anda untuk mengonfirmasi:'}',
                    textAlign: TextAlign.justify,
                    style: AppTextStyles.bodySmall,
                  ),
                  if (requiresPassword) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Kata Sandi Saat Ini',
                        prefixIcon: Icon(Icons.lock_outline_rounded),
                      ),
                      validator: (val) =>
                          val == null || val.isEmpty ? 'Kata sandi wajib diisi' : null,
                    ),
                  ],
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
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () {
                if (!requiresPassword || formKey.currentState!.validate()) {
                  Navigator.pop(ctx, true);
                }
              },
              child: const Text('Hapus Permanen'),
            ),
          ],
        ),
      );

      if (confirmed != true || !context.mounted) return;
      final enteredPassword = passwordController.text;

      await ref
          .read(profileViewModelProvider.notifier)
          .deleteAccount(password: enteredPassword);
      if (!context.mounted) return;

      final profileState = ref.read(profileViewModelProvider);
      if (profileState.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(profileState.errorMessage!),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      if (profileState.isAccountDeleted) {
        context.go('/login');
      }
    } finally {
      passwordController.dispose();
    }
  }

  Future<void> _onLinkGoogle(BuildContext context, WidgetRef ref) async {
    final result = await ref.read(authViewModelProvider.notifier).linkGoogleAccount();
    if (!context.mounted) return;

    if (result.cancelled) {
      return;
    }

    if (result.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error!),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    ref.invalidate(currentUserProfileProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Akun Google berhasil ditautkan ke profil SeaWard Anda!'),
        backgroundColor: AppColors.secondary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userProfileAsync = ref.watch(currentUserProfileProvider);
    final authState = ref.watch(authViewModelProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Segarkan Profil & Saldo Poin',
            onPressed: () => ref.invalidate(currentUserProfileProvider),
          ),
          if (userProfileAsync.valueOrNull != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Ubah Profil',
              onPressed: () => _showEditProfileDialog(
                context,
                ref,
                userProfileAsync.valueOrNull!,
              ),
            ),
        ],
      ),
      body: userProfileAsync.when(
        data: (user) {
          if (user == null) {
            return const Center(child: Text('Data profil tidak ditemukan.'));
          }

          final reportsAsync = ref.watch(userReportsStreamProvider(user.id));
          final reports = reportsAsync.valueOrNull ?? [];
          final totalReports = reports.length;
          final verifiedReports = reports
              .where((r) => r.statusVerifikasi == AppConstants.statusVerified)
              .length;

          // Saldo poin diambil langsung dari database MySQL Laragon (`users.points`)
          final points = user.points;

          final initial = user.nama.isNotEmpty ? user.nama[0].toUpperCase() : 'U';
          final hasPhoto = user.foto != null && user.foto!.trim().isNotEmpty;
          final roleText = user.isAdmin
              ? 'Administrator Sistem'
              : (AppConstants.userBackgrounds[user.latarBelakang] ??
                  'Pelapor Konservasi');

          return RefreshIndicator(
            onRefresh: () async {
              ref.read(apiClientServiceProvider).resetReachabilityCache();
              ref.invalidate(currentUserProfileProvider);
              await ref.read(currentUserProfileProvider.future);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.tabScrollPadding(
                context,
                top: 20,
              ),
              child: Column(
                children: [
                  // ============================================================
                  // 1. AVATAR, NAME & ROLE HEADER
                  // ============================================================
                  Center(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.2),
                                blurRadius: 16,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 44,
                            backgroundColor: AppColors.primary,
                            backgroundImage: hasPhoto
                                ? CachedNetworkImageProvider(user.foto!)
                                : null,
                            onBackgroundImageError:
                                hasPhoto ? (_, __) {} : null,
                            child: hasPhoto
                                ? null
                                : Text(
                                    initial,
                                    style: AppTextStyles.displayMedium.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          user.nama,
                          style: AppTextStyles.headlineSmall.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: user.isAdmin
                                ? AppColors.secondary.withValues(alpha: 0.14)
                                : AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            roleText,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: user.isAdmin
                                  ? AppColors.secondary
                                  : (isDark
                                      ? AppColors.secondaryLight
                                      : AppColors.primary),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          user.email,
                          style: AppTextStyles.caption.copyWith(
                            color: isDark
                                ? AppColors.onSurfaceVariantDark
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0),

                  const SizedBox(height: 22),

                  if (user.mysqlId == null) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.warning),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.sync_problem_rounded,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              kReleaseMode
                                  ? 'Server poin sedang tidak terjangkau. Periksa koneksi internet Anda lalu ketuk Segarkan.'
                                  : 'Server Poin belum terjangkau. Pastikan backend Node.js berjalan di port 3000 lalu ketuk Segarkan.',
                              style: AppTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.tonal(
                            onPressed: () =>
                                ref.invalidate(currentUserProfileProvider),
                            child: const Text('Segarkan'),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // ============================================================
                  // 2. 3-COLUMN STATS BAR (Laporan | Terverifikasi | Saldo Poin MySQL)
                  // ============================================================
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                      border: Border.all(
                        color: isDark
                            ? AppColors.glassBorderDark
                            : const Color(0xFFE2ECF5),
                      ),
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildStatColumn(
                              value: '$totalReports',
                              label: 'Laporan',
                              valueColor:
                                  isDark ? Colors.white : AppColors.primaryDark,
                              isDark: isDark,
                            ),
                          ),
                          VerticalDivider(
                            width: 1,
                            thickness: 1,
                            color: isDark
                                ? AppColors.glassBorderDark
                                : const Color(0xFFE2ECF5),
                          ),
                          Expanded(
                            child: _buildStatColumn(
                              value: '$verifiedReports',
                              label: 'Terverifikasi',
                              valueColor: AppColors.secondary,
                              isDark: isDark,
                            ),
                          ),
                          VerticalDivider(
                            width: 1,
                            thickness: 1,
                            color: isDark
                                ? AppColors.glassBorderDark
                                : const Color(0xFFE2ECF5),
                          ),
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _openRedeemPoints(context, ref),
                              child: _buildStatColumn(
                                value: '$points',
                                label: 'Saldo Poin',
                                valueColor:
                                    isDark ? Colors.white : AppColors.primaryDark,
                                isDark: isDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                      .animate(delay: 60.ms)
                      .fadeIn(duration: 300.ms)
                      .slideY(begin: 0.05, end: 0),

                  const SizedBox(height: 16),

                  // ============================================================
                  // 3. BIND / LINK AKUN & METODE MASUK TERTAUT (FITUR 1)
                  // ============================================================
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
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
                            Icon(
                              Icons.verified_user_outlined,
                              size: 20,
                              color: isDark
                                  ? AppColors.secondaryLight
                                  : AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Metode Masuk & Penautan Akun',
                              style: AppTextStyles.titleSmall.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Baris Email & Password
                        _buildProviderRow(
                          iconWidget: Icon(
                            Icons.mail_outline_rounded,
                            size: 20,
                            color: isDark
                                ? AppColors.secondaryLight
                                : AppColors.primaryDark,
                          ),
                          title: 'Email & Kata Sandi',
                          subtitle: user.email,
                          isLinked: user.hasPasswordLinked,
                          isDark: isDark,
                        ),

                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Divider(height: 1),
                        ),

                        // Baris Google (dengan tombol Tautkan jika belum tertaut)
                        _buildProviderRow(
                          iconWidget: const CustomPaint(
                            size: Size(18, 18),
                            painter: GoogleLogoPainter(),
                          ),
                          title: 'Akun Google',
                          subtitle: user.hasGoogleLinked
                              ? 'Sudah tertaut untuk login satu ketukan'
                              : 'Belum tertaut — tautkan agar bisa masuk via Google',
                          isLinked: user.hasGoogleLinked,
                          isDark: isDark,
                          trailingAction: user.hasGoogleLinked
                              ? null
                              : FilledButton.tonalIcon(
                                  onPressed: authState.isGoogleLoading
                                      ? null
                                      : () => _onLinkGoogle(context, ref),
                                  icon: authState.isGoogleLoading
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.link_rounded, size: 18),
                                  label: Text(
                                    authState.isGoogleLoading
                                        ? 'Menautkan...'
                                        : 'Tautkan',
                                    style: AppTextStyles.labelSmall.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  )
                      .animate(delay: 100.ms)
                      .fadeIn(duration: 300.ms)
                      .slideY(begin: 0.05, end: 0),

                  const SizedBox(height: 16),

                  // ============================================================
                  // 4. MENU LIST CONTAINER
                  // ============================================================
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                      border: Border.all(
                        color: isDark
                            ? AppColors.glassBorderDark
                            : const Color(0xFFE2ECF5),
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: Column(
                        children: [
                          if (isAdmin) ...[
                            _buildProfileMenuTile(
                              icon: Icons.admin_panel_settings_outlined,
                              title: 'Dashboard Administrator',
                              subtitle:
                                  'Kelola user, poin, penarikan dana, & verifikasi',
                              isDark: isDark,
                              onTap: () => context.push('/admin/dashboard'),
                            ),
                            const Divider(height: 1),
                          ],
                          _buildProfileMenuTile(
                            icon: Icons.account_balance_wallet_outlined,
                            title: 'Tukar Poin Jadi Uang',
                            subtitle:
                                'Cairkan ke DANA, GoPay, OVO, ShopeePay, atau Bank',
                            isDark: isDark,
                            onTap: () => _openRedeemPoints(context, ref),
                          ),
                          const Divider(height: 1),
                          _buildProfileMenuTile(
                            icon: Icons.receipt_long_outlined,
                            title: 'Riwayat Penarikan & Mutasi Poin',
                            subtitle:
                                'Pantau status pencairan dana & histori poin',
                            isDark: isDark,
                            onTap: () => context.push('/withdrawal-history'),
                          ),
                          const Divider(height: 1),
                          _buildProfileMenuTile(
                            icon: Icons.settings_outlined,
                            title: 'Pengaturan',
                            subtitle: 'Mode tampilan terang/gelap & preferensi',
                            isDark: isDark,
                            onTap: () => context.push('/settings'),
                          ),
                          const Divider(height: 1),
                          _buildProfileMenuTile(
                            icon: Icons.history_rounded,
                            title: 'Riwayat Laporan Saya',
                            subtitle: 'Pantau status verifikasi & draf offline',
                            isDark: isDark,
                            onTap: () => context.push('/report-history'),
                          ),
                          const Divider(height: 1),
                          _buildProfileMenuTile(
                            icon: Icons.military_tech_outlined,
                            title: 'Kuis & Koleksi Lencana',
                            subtitle: '10 Level Petualangan & Riwayat Skor',
                            isDark: isDark,
                            onTap: () => context.push('/quizzes'),
                          ),
                          const Divider(height: 1),
                          _buildProfileMenuTile(
                            icon: Icons.favorite_border_rounded,
                            title: 'Biota Favorit Saya',
                            isDark: isDark,
                            onTap: () => context.push('/favorites'),
                          ),
                          const Divider(height: 1),
                          _buildProfileMenuTile(
                            icon: Icons.help_outline_rounded,
                            title: 'Bantuan & Kontak Darurat',
                            subtitle: 'Instansi BKSDA, BPSPL & DKP Kepulauan Riau',
                            isDark: isDark,
                            onTap: () => context.push('/emergency-contacts'),
                          ),
                          const Divider(height: 1),
                          _buildProfileMenuTile(
                            icon: Icons.info_outline_rounded,
                            title: 'Tentang SeaWard & Privasi',
                            isDark: isDark,
                            onTap: () => context.push('/privacy-policy'),
                          ),
                        ],
                      ),
                    ),
                  )
                      .animate(delay: 140.ms)
                      .fadeIn(duration: 300.ms)
                      .slideY(begin: 0.05, end: 0),

                  const SizedBox(height: 24),

                  // ============================================================
                  // 5. OUTLINED RED LOGOUT BUTTON
                  // ============================================================
                  SizedBox(
                    width: double.infinity,
                    height: AppSpacing.buttonHeight,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await ref.read(authViewModelProvider.notifier).logout();
                        if (context.mounted) context.go('/login');
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        backgroundColor: AppColors.error.withValues(alpha: 0.05),
                        side: BorderSide(
                          color: AppColors.error.withValues(alpha: 0.45),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.buttonRadius),
                        ),
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 20),
                      label: Text(
                        'Keluar',
                        style:
                            AppTextStyles.buttonText.copyWith(color: AppColors.error),
                      ),
                    ),
                  ).animate(delay: 200.ms).fadeIn(duration: 300.ms),

                  const SizedBox(height: 12),

                  // Delete Account Link
                  TextButton.icon(
                    onPressed: () => _showDeleteAccountDialog(context, ref, user),
                    style: TextButton.styleFrom(
                      foregroundColor: isDark
                          ? AppColors.onSurfaceVariantDark
                          : AppColors.onSurfaceVariant,
                    ),
                    icon: const Icon(Icons.delete_forever_outlined, size: 18),
                    label: Text(
                      'Hapus Akun Permanen',
                      style: AppTextStyles.caption.copyWith(
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) {
          final cleanMsg = err
              .toString()
              .replaceFirst('AppException(code: ', '')
              .replaceAll(RegExp(r'^[^,]+,\s*message:\s*'), '')
              .replaceFirst(RegExp(r'\)$'), '');
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 48,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Gagal Memuat Profil dari Server API',
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    cleanMsg,
                    style: AppTextStyles.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => ref.invalidate(currentUserProfileProvider),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Coba Lagi'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () async {
                      await ref.read(authViewModelProvider.notifier).logout();
                      if (context.mounted) context.go('/login');
                    },
                    child: const Text('Keluar Sesi'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProviderRow({
    required Widget iconWidget,
    required String title,
    required String subtitle,
    required bool isLinked,
    required bool isDark,
    Widget? trailingAction,
  }) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceVariantDark : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
          ),
          child: iconWidget,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTextStyles.caption.copyWith(
                  color: isDark
                      ? AppColors.onSurfaceVariantDark
                      : AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (trailingAction != null)
          trailingAction
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isLinked
                  ? AppColors.secondary.withValues(alpha: 0.14)
                  : Colors.grey.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLinked) ...[
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 14,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  isLinked ? 'Tertaut' : 'Tidak Aktif',
                  style: AppTextStyles.caption.copyWith(
                    color: isLinked ? AppColors.secondary : Colors.grey,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildStatColumn({
    required String value,
    required String label,
    required Color valueColor,
    required bool isDark,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppTextStyles.headlineSmall.copyWith(
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color:
                isDark ? AppColors.onSurfaceVariantDark : AppColors.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildProfileMenuTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: isDark ? AppColors.secondaryLight : AppColors.primaryDark,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: AppTextStyles.titleSmall.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: AppTextStyles.caption.copyWith(
                color: isDark
                    ? AppColors.onSurfaceVariantDark
                    : AppColors.onSurfaceVariant,
              ),
            )
          : null,
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: isDark
            ? AppColors.onSurfaceVariantDark
            : AppColors.onSurfaceVariant,
      ),
    );
  }
}
