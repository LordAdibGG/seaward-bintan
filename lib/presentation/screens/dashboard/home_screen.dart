import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/presentation/widgets/app_logo.dart';
import 'package:seaward/presentation/widgets/biota_card.dart';
import 'package:seaward/presentation/widgets/marine_weather_card.dart';
import 'package:seaward/presentation/widgets/public_report_card.dart';
import 'package:seaward/presentation/widgets/status_badge.dart';
import 'package:seaward/presentation/widgets/sw_widgets.dart';
import 'package:seaward/viewmodels/catalog_viewmodel.dart';
import 'package:seaward/viewmodels/home_viewmodel.dart';
import 'package:seaward/viewmodels/notification_viewmodel.dart';
import 'package:seaward/viewmodels/points_admin_viewmodel.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedCategoryIndex = 0;
  bool _announcementDismissed = false;
  bool _isOpeningSubRoute = false;
  final List<String> _categories = [
    'Semua',
    'Mamalia',
    'Reptil',
    'Ikan Hiu & Pari',
    'Karang & Moluska',
    'Lamun & Alga',
  ];

  Future<void> _pushAndRefreshPoints(String route) async {
    if (_isOpeningSubRoute) return;
    _isOpeningSubRoute = true;
    try {
      await context.push(route);
      if (!mounted) return;
      ref.invalidate(currentUserProfileProvider);
      ref.invalidate(userPointSummaryProvider);
    } finally {
      _isOpeningSubRoute = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeViewModelProvider);
    final userProfile = ref.watch(currentUserProfileProvider);
    final publicReportsAsync = ref.watch(publicReportsStreamProvider);
    final remoteConfig = ref.watch(remoteAppConfigProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final user = userProfile.valueOrNull;
    final userName = user?.nama.isNotEmpty == true ? user!.nama : 'Nelayan';
    final notifUserId = ref.watch(currentNotificationUserIdProvider);
    final unreadNotifCount =
        ref.watch(unreadNotificationCountProvider(notifUserId));

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.read(apiClientServiceProvider).resetReachabilityCache();
          ref.invalidate(bintanMarineWeatherProvider);
          ref.invalidate(currentUserProfileProvider);
          ref.invalidate(userPointSummaryProvider);
          final updatedConfig =
              await ref.read(firebaseSuiteProvider).refreshRemoteConfig();
          ref.read(remoteAppConfigProvider.notifier).state = updatedConfig;
          await ref.read(homeViewModelProvider.notifier).loadHomeData(user?.id);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppSpacing.tabScrollPadding(
            context,
            horizontal: 0,
            top: 0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ============================================================
              // 1. HERO OCEAN BANNER + FLOATING "LAPOR TEMUAN" CTA
              // ============================================================
              Stack(
                clipBehavior: Clip.none,
                children: [
                  // Ocean Hero Background
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top + 12,
                      left: 20,
                      right: 20,
                      bottom: 48,
                    ),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF08376B),
                          Color(0xFF0B5FA5),
                          Color(0xFF1577C8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(28),
                      ),
                    ),
                    child: CustomPaint(
                      painter: _HeroOceanWavesPainter(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top Bar: SeaWard Logo + Actions
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const AppLogo(
                                size: 40,
                                variant: AppLogoVariant.horizontal,
                                color: Colors.white,
                              ),
                              Row(
                                children: [
                                  _buildHeroIconButton(
                                    icon: Icons.phone_in_talk_outlined,
                                    tooltip: 'Kontak Darurat',
                                    onTap: () => context.push('/emergency-contacts'),
                                  ),
                                  const SizedBox(width: 6),
                                  _buildHeroIconButton(
                                    icon: Icons.notifications_none_rounded,
                                    tooltip: 'Notifikasi',
                                    badgeCount: unreadNotifCount,
                                    onTap: () => context.push('/notifications'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Greeting & Marine Illustration Row
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Halo, $userName!',
                                      style: AppTextStyles.headlineLarge.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Bersama kita jaga laut Bintan\nuntuk masa depan.',
                                      style: AppTextStyles.bodyMedium.copyWith(
                                        color: Colors.white.withValues(alpha: 0.9),
                                        height: 1.45,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: Colors.white.withValues(alpha: 0.25),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.verified_user_outlined,
                                            size: 14,
                                            color: AppColors.secondaryLight,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Kuota Lapor: ${homeState.todayReportCount}/${AppConstants.maxReportsPerDay} hari ini',
                                            style: AppTextStyles.labelSmall.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Maritime Vessel / Sea Emblem
                              Container(
                                width: 84,
                                height: 84,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    width: 1.5,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.directions_boat_filled_rounded,
                                  color: Colors.white,
                                  size: 42,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Prominent Pill Button "Lapor Temuan" overlapping bottom of Hero
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: -26,
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0B5FA5), Color(0xFF08376B)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryDark.withValues(alpha: 0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(32),
                        child: InkWell(
                          onTap: () => context.go('/report'),
                          borderRadius: BorderRadius.circular(32),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.camera_alt_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                Expanded(
                                  child: Text(
                                    'Lapor Temuan',
                                    textAlign: TextAlign.center,
                                    style: AppTextStyles.titleMedium.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.15),
                  ),
                ],
              ),

              const SizedBox(height: 38),

              // ============================================================
              // 2. ADMIN PANEL BANNER (If Admin)
              // ============================================================
              if (isAdmin)
                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pagePaddingH,
                    vertical: 6,
                  ),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primaryDark, AppColors.primary],
                    ),
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.admin_panel_settings_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Panel Administrator Aktif',
                              style: AppTextStyles.titleSmall.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Kelola verifikasi laporan masuk dan katalog biota.',
                              style: AppTextStyles.caption.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton(
                        onPressed: () => context.push('/admin/dashboard'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.secondary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(64, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        child: const Text('Buka'),
                      ),
                    ],
                  ),
                ),

              // ============================================================
              // 2B. DOMPET POIN & TUKAR POIN JADI UANG (MYSQL LARAGON)
              // ============================================================
              if (user != null)
                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pagePaddingH,
                    vertical: 6,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                    border: Border.all(
                      color: AppColors.secondary.withValues(alpha: 0.4),
                      width: 1.2,
                    ),
                    boxShadow: isDark
                        ? []
                        : [
                            BoxShadow(
                              color: AppColors.primaryDark.withValues(alpha: 0.05),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.stars_rounded,
                          color: AppColors.secondary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Saldo Poin Anda: ${user.points} Poin',
                              style: AppTextStyles.titleSmall.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Tukarkan poin ke DANA, GoPay, OVO, ShopeePay & Bank',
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
                      FilledButton.tonal(
                        onPressed: () =>
                            _pushAndRefreshPoints('/redeem-points'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(64, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: const Text('Tukar Poin'),
                      ),
                    ],
                  ),
                ),

              // ============================================================
              // 3. QUICK ACCESS STRIP (Riwayat, Laporan Publik, Kuis 10 Level)
              // ============================================================
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pagePaddingH,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildQuickActionTile(
                        icon: Icons.history_rounded,
                        label: 'Riwayat Saya',
                        isDark: isDark,
                        onTap: () => context.push('/report-history'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildQuickActionTile(
                        icon: Icons.public_rounded,
                        label: 'Laporan Publik',
                        isDark: isDark,
                        onTap: () => context.push('/public-reports'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildQuickActionTile(
                        icon: Icons.military_tech_rounded,
                        label: 'Kuis 10 Level',
                        isDark: isDark,
                        onTap: () => _pushAndRefreshPoints('/quizzes'),
                      ),
                    ),
                  ],
                ),
              ),

              // ============================================================
              // 3.5. FIREBASE REMOTE CONFIG BULLETIN (100% Free Spark Feature)
              // ============================================================
              if (!_announcementDismissed &&
                  remoteConfig.announcementText.isNotEmpty)
                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pagePaddingH,
                    vertical: 6,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.primary.withValues(alpha: 0.18)
                        : const Color(0xFFEAF3FB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.campaign_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          remoteConfig.announcementText,
                          style: AppTextStyles.caption.copyWith(
                            color: isDark
                                ? Colors.white
                                : AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () =>
                            setState(() => _announcementDismissed = true),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: isDark
                                ? Colors.white70
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // ============================================================
              // 4. LIVE MARITIME WEATHER & WAVE REST API CARD
              // ============================================================
              if (remoteConfig.enableLiveWeather) const MarineWeatherCard(),

              // ============================================================
              // 5. SECTION: LAPORAN TERAKHIR (Sesuai Mockup)
              // ============================================================
              const SizedBox(height: 6),
              SectionHeader(
                title: 'Laporan Terakhir',
                trailingLabel: 'Lihat Semua',
                onTrailingTap: () => context.push('/public-reports'),
              ),
              publicReportsAsync.when(
                data: (reports) {
                  if (reports.isEmpty) {
                    return Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.pagePaddingH,
                      ),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : AppColors.surface,
                        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                        border: Border.all(
                          color: isDark
                              ? AppColors.glassBorderDark
                              : const Color(0xFFE2ECF5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.waves_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Belum ada laporan terverifikasi. Jadilah yang pertama melaporkan temuan biota!',
                              style: AppTextStyles.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  final latestReports = reports.take(3).toList();
                  return Column(
                    children: latestReports
                        .map(
                          (report) => PublicReportCard(
                            report: report,
                            onTap: () => context.push('/public-reports'),
                          ),
                        )
                        .toList(),
                  );
                },
                loading: () => const ShimmerLoader(count: 2, height: 100),
                error: (err, stack) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Gagal memuat laporan: $err'),
                ),
              ),

              // ============================================================
              // 6. SECTION: KENALI BIOTA LAUT (3-Card Row + Filter + List)
              // ============================================================
              const SizedBox(height: 12),
              SectionHeader(
                title: 'Kenali Biota Laut',
                trailingLabel: 'Lihat Semua',
                onTrailingTap: () => context.go('/catalog'),
              ),

              // 3-Column Showcase Cards (matching Mockup "Penyu | Ikan Paus | Terumbu Karang")
              if (homeState.featuredBiota.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pagePaddingH,
                    vertical: 4,
                  ),
                  child: Row(
                    children: homeState.featuredBiota.take(3).map((biota) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: _buildMiniBiotaShowcaseCard(context, biota, isDark),
                        ),
                      );
                    }).toList(),
                  ),
                ),

              const SizedBox(height: 12),

              // Category Filter Chips
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pagePaddingH,
                  ),
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    return CategoryChip(
                      label: cat,
                      isSelected: _selectedCategoryIndex == index,
                      onTap: () {
                        setState(() => _selectedCategoryIndex = index);
                        const groupIds = [
                          'semua',
                          'mamalia_laut',
                          'reptil_laut',
                          'ikan',
                          'moluska',
                          'karang_lamun',
                        ];
                        final groupId =
                            index < groupIds.length ? groupIds[index] : 'semua';
                        ref
                            .read(catalogViewModelProvider.notifier)
                            .setSelectedGroup(groupId);
                        if (index > 0) {
                          context.go('/catalog');
                        }
                      },
                    );
                  },
                ),
              ),

              const SizedBox(height: 8),

              // Detailed Featured Biota Cards
              if (homeState.featuredBiota.isNotEmpty)
                Column(
                  children: homeState.featuredBiota
                      .take(4)
                      .map(
                        (biota) => BiotaCard(
                          biota: biota,
                          onTap: () => context.push('/catalog/${biota.id}'),
                        ),
                      )
                      .toList(),
                )
              else
                const ShimmerLoader(count: 2, height: 140),

              // ============================================================
              // 7. PANDUAN TABEL STATUS KONSERVASI IUCN
              // ============================================================
              const SizedBox(height: 16),
              const SectionHeader(
                title: 'Panduan Status Konservasi IUCN',
                subtitle: 'Kategori status keterancaman satwa berdasarkan IUCN Red List',
              ),
              _buildIucnGuideTable(context, isDark),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    final badgeLabel = NotificationBadgeHelper.formatBadgeLabel(badgeCount);
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: Colors.white.withValues(alpha: 0.14),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Center(
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
              ),
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              right: 4,
              top: 4,
              child: IgnorePointer(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badgeLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMiniBiotaShowcaseCard(
    BuildContext context,
    dynamic biota,
    bool isDark,
  ) {
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.surface;
    final borderColor = isDark ? AppColors.glassBorderDark : const Color(0xFFE2ECF5);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => context.push('/catalog/${biota.id}'),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AspectRatio(
                    aspectRatio: 1.05,
                    child: BiotaCard.buildBiotaImage(context, biota),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  biota.namaLokal,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionTile({
    required IconData icon,
    required String label,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final bg = isDark ? AppColors.surfaceDark : AppColors.surface;
    final border = isDark ? AppColors.glassBorderDark : const Color(0xFFE2ECF5);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: isDark ? AppColors.secondaryLight : AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIucnGuideTable(BuildContext context, bool isDark) {
    const iucnList = [
      (
        code: 'CR',
        name: 'Critically Endangered',
        desc: 'Kritis (Sangat Terancam Punah)',
      ),
      (
        code: 'EN',
        name: 'Endangered',
        desc: 'Genting (Terancam Punah)',
      ),
      (
        code: 'VU',
        name: 'Vulnerable',
        desc: 'Rentan (Menghadapi Risiko Tinggi)',
      ),
      (
        code: 'NT',
        name: 'Near Threatened',
        desc: 'Hampir Terancam',
      ),
      (
        code: 'LC',
        name: 'Least Concern',
        desc: 'Risiko Rendah',
      ),
      (
        code: 'DD',
        name: 'Data Deficient',
        desc: 'Kurang Data / Informasi Kurang',
      ),
      (
        code: 'NE',
        name: 'Not Evaluated',
        desc: 'Belum Dievaluasi oleh IUCN',
      ),
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.pagePaddingH, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(
          color: isDark ? AppColors.glassBorderDark : const Color(0xFFE2ECF5),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius - 1),
        child: Column(
          children: [
            // Header Title Bar with Icon
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.primary.withValues(alpha: 0.2)
                    : AppColors.primaryContainer,
                border: Border(
                  bottom: BorderSide(
                    color: isDark ? AppColors.glassBorderDark : const Color(0xFFD6E4F0),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.menu_book_rounded,
                    color: isDark ? AppColors.secondaryLight : AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tingkat Status Konservasi Biota Laut',
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.onSurfaceDark : AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Table Column Headers
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              color: isDark ? AppColors.backgroundDark : const Color(0xFFF4F8FC),
              child: Row(
                children: [
                  SizedBox(
                    width: 54,
                    child: Text(
                      'Kode',
                      style: AppTextStyles.labelSmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.onSurfaceVariantDark : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 5,
                    child: Text(
                      'Nama Status',
                      style: AppTextStyles.labelSmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.onSurfaceVariantDark : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 6,
                    child: Text(
                      'Keterangan',
                      style: AppTextStyles.labelSmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.onSurfaceVariantDark : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Table Rows
            ...iucnList.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              final isEven = idx % 2 == 0;
              final isLast = idx == iucnList.length - 1;

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: isEven
                      ? (isDark ? Colors.white.withValues(alpha: 0.02) : const Color(0xFFF9FBFD))
                      : Colors.transparent,
                  border: isLast
                      ? null
                      : Border(
                          bottom: BorderSide(
                            color: isDark
                                ? AppColors.glassBorderDark
                                : const Color(0xFFEEF4F9),
                          ),
                        ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 54,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: IucnBadge(status: item.code),
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: Text(
                        item.name,
                        style: AppTextStyles.labelSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 6,
                      child: Text(
                        item.desc,
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 11,
                          color: isDark
                              ? AppColors.onSurfaceVariantDark
                              : AppColors.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),

            // Table Footer Note
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? AppColors.backgroundDark : const Color(0xFFF4F8FC),
                border: Border(
                  top: BorderSide(
                    color: isDark ? AppColors.glassBorderDark : const Color(0xFFE2ECF5),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.public_rounded,
                    size: 14,
                    color: isDark ? AppColors.onSurfaceVariantDark : AppColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Sumber: International Union for Conservation of Nature (IUCN)',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10,
                        fontStyle: FontStyle.italic,
                        color: isDark
                            ? AppColors.onSurfaceVariantDark
                            : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom Painter untuk gelombang dekoratif di latar Hero Beranda
class _HeroOceanWavesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final wave1 = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    final path1 = Path()
      ..moveTo(0, h * 0.65)
      ..cubicTo(w * 0.3, h * 0.50, w * 0.65, h * 0.85, w, h * 0.60)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(path1, wave1);

    final wave2 = Paint()
      ..color = AppColors.secondary.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;

    final path2 = Path()
      ..moveTo(0, h * 0.80)
      ..cubicTo(w * 0.4, h * 0.95, w * 0.75, h * 0.68, w, h * 0.82)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(path2, wave2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
