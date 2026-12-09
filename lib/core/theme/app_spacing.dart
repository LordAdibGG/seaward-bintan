import 'package:flutter/widgets.dart';

/// SeaWard Design System — Spacing & Layout Constants
/// Spacing: 8dp, 16dp, 24dp, 32dp | Card Radius: 16dp | Button Radius: 12dp | Min Touch Target: 48dp
class AppSpacing {
  AppSpacing._();

  // Grid multiples (8dp system)
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
  static const double xxxl = 64.0;

  // Page padding
  static const double pagePaddingH = 16.0;
  static const double pagePaddingV = 16.0;

  // Card internals (Radius Kartu: 16dp)
  static const double cardPadding = 16.0;
  static const double cardPaddingLg = 20.0;
  static const double cardRadius = 16.0;
  static const double cardRadiusSm = 12.0;

  // Input (Radius: 12dp)
  static const double inputRadius = 12.0;
  static const double inputPaddingH = 16.0;
  static const double inputPaddingV = 14.0;

  // Button (Radius Tombol: 12dp, Min Touch Target: 48dp)
  static const double buttonRadius = 12.0;
  static const double buttonHeight = 50.0;
  static const double buttonHeightSm = 48.0;
  static const double buttonPaddingH = 24.0;

  // Bottom Nav & Safe Clearance
  static const double bottomNavHeight = 68.0;
  static const double scrollBottomClearance = 32.0;
  static const double fabBottomClearance = 92.0;

  // Icon sizes
  static const double iconSm = 18.0;
  static const double iconMd = 24.0;
  static const double iconLg = 32.0;
  static const double iconXl = 48.0;

  // Avatar sizes
  static const double avatarSm = 36.0;
  static const double avatarMd = 48.0;
  static const double avatarLg = 64.0;
  static const double avatarXl = 96.0;

  // Section header
  static const double sectionTitlePaddingV = 12.0;

  /// Padding bawah seragam untuk konten scrollable di dalam tab `MainScaffoldShell`
  /// agar item atau tombol paling bawah selalu mudah ditekan dan tidak menempel ke Navigation Bar.
  static EdgeInsets tabScrollPadding(
    BuildContext context, {
    double horizontal = pagePaddingH,
    double top = pagePaddingV,
    double extraBottom = scrollBottomClearance,
  }) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return EdgeInsets.fromLTRB(
      horizontal,
      top,
      horizontal,
      safeBottom + extraBottom,
    );
  }

  /// Padding bawah seragam untuk halaman rute penuh (pushed route di luar shell)
  /// agar aman dari gesture bar / 3-button navigation bar sistem Android 15+ (edge-to-edge)
  /// maupun FloatingActionButton.
  static EdgeInsets pageScrollPadding(
    BuildContext context, {
    double horizontal = pagePaddingH,
    double top = pagePaddingV,
    bool hasFab = false,
    double? customBottom,
  }) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final clearance =
        customBottom ?? (hasFab ? fabBottomClearance : scrollBottomClearance);
    return EdgeInsets.fromLTRB(
      horizontal,
      top,
      horizontal,
      safeBottom + clearance,
    );
  }
}
