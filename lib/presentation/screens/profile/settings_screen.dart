import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/services/notification_service.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/presentation/widgets/app_logo.dart';
import 'package:seaward/viewmodels/profile_viewmodel.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _pushNotifications = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentThemeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: ListView(
          padding: EdgeInsets.only(
            left: AppSpacing.pagePaddingH,
            right: AppSpacing.pagePaddingH,
            top: AppSpacing.pagePaddingV,
            bottom: MediaQuery.of(context).padding.bottom + 56,
          ),
          children: [
            // Section: Tampilan & Tema
            _buildSectionHeader('TAMPILAN & TEMA'),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: Icon(
                      isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text('Tema Gelap', style: AppTextStyles.titleSmall),
                    subtitle: Text(
                      isDark ? 'Mode gelap aktif' : 'Mode terang aktif',
                      style: AppTextStyles.caption,
                    ),
                    value: currentThemeMode == ThemeMode.dark,
                    onChanged: (val) {
                      ref.read(themeModeProvider.notifier).state =
                          val ? ThemeMode.dark : ThemeMode.light;
                    },
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.06),
            const SizedBox(height: 24),

            // Section: Notifikasi
            _buildSectionHeader('NOTIFIKASI'),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: Icon(
                      Icons.notifications_active_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text('Notifikasi Laporan & Kuis', style: AppTextStyles.titleSmall),
                    subtitle: Text(
                      'Pemberitahuan verifikasi laporan dan event konservasi',
                      style: AppTextStyles.caption,
                    ),
                    value: _pushNotifications,
                    onChanged: (val) {
                      setState(() => _pushNotifications = val);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(val ? 'Notifikasi diaktifkan' : 'Notifikasi dinonaktifkan'),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 60.ms, duration: 300.ms).slideY(begin: 0.06),
            const SizedBox(height: 24),

            // Section: Ekosistem Cloud Firebase (hanya tampil pada mode debug/pengembangan)
            if (!kReleaseMode) ...[
              _buildSectionHeader('LAYANAN CLOUD FIREBASE'),
              _buildFirebaseSuiteCard(context, isDark)
                  .animate()
                  .fadeIn(delay: 120.ms, duration: 320.ms)
                  .slideY(begin: 0.06),
              const SizedBox(height: 24),
            ],

            // Section: Bahasa & Bantuan
            _buildSectionHeader('LAINNYA'),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.language_rounded, color: theme.colorScheme.primary),
                    title: Text('Bahasa Aplikasi', style: AppTextStyles.titleSmall),
                    trailing: Text('Bahasa Indonesia', style: AppTextStyles.bodySmall),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Aplikasi saat ini berbahasa Indonesia baku.')),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.privacy_tip_outlined, color: theme.colorScheme.primary),
                    title: Text('Kebijakan Privasi', style: AppTextStyles.titleSmall),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/privacy-policy'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.info_outline_rounded, color: theme.colorScheme.primary),
                    title: Text('Tentang SeaWard', style: AppTextStyles.titleSmall),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _showAboutDialog(context),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 180.ms, duration: 320.ms).slideY(begin: 0.06),
            const SizedBox(height: 32),

            // Section: Akun & Keamanan
            _buildSectionHeader('AKUN & KEAMANAN'),
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.delete_forever_rounded, color: AppColors.error),
                title: Text(
                  'Hapus Akun & Data Pribadi',
                  style: AppTextStyles.titleSmall.copyWith(color: AppColors.error),
                ),
                subtitle: Text(
                  'Menghapus akun dan menganonimkan data laporan konservasi',
                  style: AppTextStyles.caption,
                ),
                onTap: () => _confirmDeleteAccount(context),
              ),
            ).animate().fadeIn(delay: 240.ms, duration: 320.ms).slideY(begin: 0.06),
            const SizedBox(height: 36),

            // Footer version (Dinaikkan agar tidak tertutup Android Navigation Bar)
            Center(
              child: Column(
                children: [
                  const AppLogo(size: 42, variant: AppLogoVariant.icon),
                  const SizedBox(height: 8),
                  Text(
                    'SeaWard v1.0.0',
                    style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'BPSPL Padang Satker Tanjungpinang • Bintan',
                    style: AppTextStyles.caption.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 300.ms, duration: 350.ms),
            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: AppTextStyles.badge.copyWith(
          letterSpacing: 1.2,
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
        ),
      ),
    );
  }

  Widget _buildFirebaseSuiteCard(BuildContext context, bool isDark) {
    final services = [
      (
        'Firebase Authentication',
        'Autentikasi Email/Password & Manajemen Sesi',
        Icons.verified_user_rounded,
      ),
      (
        'Cloud Firestore Database',
        'Real-Time Stream + Offline Persistence Cache',
        Icons.storage_rounded,
      ),
      (
        'Firestore Photo Storage',
        'Penyimpanan & Kompresi Otomatis Foto Lapangan',
        Icons.photo_library_rounded,
      ),
      (
        'Firebase Cloud Messaging (FCM)',
        'Topik "seaward_bintan" + Notifikasi Real-Time Status Laporan',
        Icons.notifications_active_rounded,
      ),
      (
        'Firebase Analytics',
        'Pelacakan Aktivitas Konservasi, Katalog Biota & Kuis',
        Icons.insights_rounded,
      ),
    ];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.cloud_done_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Project: seaward-bintan',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Paket Spark (Rp 0/bulan • 100% Gratis Selamanya)',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            ...services.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(s.$3, size: 18, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.$1,
                            style: AppTextStyles.labelLarge.copyWith(
                              fontSize: 13,
                            ),
                          ),
                          Text(s.$2, style: AppTextStyles.caption),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Aktif',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await ref
                          .read(firebaseSuiteProvider)
                          .logSearchBiota('tes_analytics_seaward');
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Event uji coba berhasil dikirim ke Firebase Analytics!',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.insights_rounded, size: 18),
                    label: const Text(
                      'Tes Analytics',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      await NotificationService.instance.showLocalNotification(
                        id: 999,
                        title: 'Peringatan Laut SeaWard',
                        body:
                            'Notifikasi Push FCM (Topik: seaward_bintan) & Local Bridge berfungsi optimal!',
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Notifikasi uji coba berhasil dikirim ke layar HP!',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(
                      Icons.notifications_active_outlined,
                      size: 18,
                    ),
                    label: const Text(
                      'Tes Push Notif',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            AppLogo(size: 32, variant: AppLogoVariant.icon),
            SizedBox(width: 12),
            Text('Tentang SeaWard'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SeaWard adalah platform pelaporan digital dan edukasi konservasi biota laut langka dilindungi di perairan pesisir Pulau Bintan.',
              textAlign: TextAlign.justify,
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 12),
            Text(
              'Dikembangkan mengacu pada standar konservasi BPSPL Padang Kementerian Kelautan dan Perikanan (KKP).',
              textAlign: TextAlign.justify,
              style: AppTextStyles.caption,
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final user = ref.read(currentUserProfileProvider).valueOrNull;
    final requiresPassword = user?.hasPasswordLinked ?? true;
    final passwordController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hapus Akun Pengguna'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  requiresPassword
                      ? 'Tindakan ini permanen. Masukkan kata sandi Anda untuk mengonfirmasi:'
                      : 'Tindakan ini permanen. Anda akan diminta memilih ulang akun Google Anda untuk mengonfirmasi penghapusan:',
                  style: AppTextStyles.bodySmall,
                ),
                if (requiresPassword) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Kata Sandi Saat Ini',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    validator: (val) =>
                        val == null || val.isEmpty ? 'Kata sandi wajib diisi' : null,
                  ),
                ],
              ],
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
}
