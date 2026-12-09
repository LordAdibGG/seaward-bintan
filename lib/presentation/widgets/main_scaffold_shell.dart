import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/presentation/widgets/offline_banner.dart';

/// Main Navigation Shell with Official SeaWard Design System Bottom Navigation Bar.
/// Menghindari nested Scaffold (Scaffold di dalam Scaffold) sehingga:
/// 1. Navigation Bar hanya didefinisikan satu kali di bawah viewport tab.
/// 2. SnackBar, BottomSheet, dan konten di dalam tab tidak pernah menimpa Navigation Bar.
/// 3. Saat keyboard terbuka (misalnya di form Lapor / pencarian Katalog), Navigation Bar
///    tidak terdorong naik menutupi area input.
class MainScaffoldShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainScaffoldShell({
    super.key,
    required this.navigationShell,
  });

  void _onDestinationSelected(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Material(
      color: isDark ? AppColors.backgroundDark : AppColors.background,
      child: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              // Inset sistem bawah sudah ditangani oleh _SeaWardBottomNav saat tampil
              removeBottom: !isKeyboardOpen,
              child: navigationShell,
            ),
          ),
          if (!isKeyboardOpen)
            _SeaWardBottomNav(
              currentIndex: navigationShell.currentIndex,
              onDestinationSelected: _onDestinationSelected,
              isDark: isDark,
            ),
        ],
      ),
    );
  }
}

class _SeaWardBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool isDark;

  const _SeaWardBottomNav({
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      _NavItem(
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: 'Beranda',
      ),
      _NavItem(
        icon: Icons.menu_book_outlined,
        selectedIcon: Icons.menu_book_rounded,
        label: 'Katalog',
      ),
      _NavItem(
        icon: Icons.add_a_photo_outlined,
        selectedIcon: Icons.add_a_photo_rounded,
        label: 'Lapor',
      ),
      _NavItem(
        icon: Icons.school_outlined,
        selectedIcon: Icons.school_rounded,
        label: 'Edukasi',
      ),
      _NavItem(
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
        label: 'Profil',
      ),
    ];

    final navBg = isDark ? AppColors.surfaceDark : AppColors.surface;
    final topBorderColor =
        isDark ? AppColors.glassBorderDark : const Color(0xFFE2ECF5);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: navBg,
        border: Border(
          top: BorderSide(color: topBorderColor, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: SafeArea(
          top: false,
          bottom: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.bottomNavHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final isSelected = currentIndex == index;
                  return Expanded(
                    child: _NavButton(
                      item: item,
                      isSelected: isSelected,
                      isDark: isDark,
                      onTap: () => onDestinationSelected(index),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

class _NavButton extends StatelessWidget {
  final _NavItem item;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = isDark ? AppColors.secondaryLight : AppColors.primary;
    final inactiveColor =
        isDark ? AppColors.onSurfaceVariantDark : AppColors.onSurfaceVariant;

    return Semantics(
      selected: isSelected,
      button: true,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? activeColor.withValues(alpha: 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: AnimatedScale(
                    scale: isSelected ? 1.08 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      isSelected ? item.selectedIcon : item.icon,
                      size: 24,
                      color: isSelected ? activeColor : inactiveColor,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? activeColor : inactiveColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
