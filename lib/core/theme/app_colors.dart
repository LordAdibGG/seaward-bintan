import 'package:flutter/material.dart';

/// SeaWard Design System — Official Ocean Blue Color Palette
/// Primer: #0B5FA5 | Gelap: #08376B | Aksen: #2EC4B6 | Latar: #F4F8FC | Error: #D64545
/// Rules: No purple/pink gradients, single accent (#2EC4B6), contrast >= 4.5:1
class AppColors {
  AppColors._();

  // ============================================================
  // 1. PRIMARY OCEAN BLUE (#0B5FA5 & #08376B)
  // ============================================================
  static const Color primary = Color(0xFF0B5FA5);
  static const Color primaryDark = Color(0xFF08376B);
  static const Color primaryLight = Color(0xFF3A82C4);
  static const Color primaryContainer = Color(0xFFE3F0FA);

  // Aliases for compatibility
  static const Color primaryBlue = Color(0xFF0B5FA5);
  static const Color navy = Color(0xFF08376B);
  static const Color darkBlue = Color(0xFF08376B);
  static const Color mediumBlue = Color(0xFF0B5FA5);
  static const Color lightBlue = Color(0xFF3A82C4);

  // ============================================================
  // 2. SINGLE ACCENT COLOR (#2EC4B6 — Marine Teal)
  // ============================================================
  static const Color secondary = Color(0xFF2EC4B6);
  static const Color secondaryDark = Color(0xFF1F9D91);
  static const Color secondaryLight = Color(0xFF6FE3D8);
  static const Color secondaryContainer = Color(0xFFE0F7F5);

  // Unified single-accent aliases (No pink/purple!)
  static const Color accent = Color(0xFF2EC4B6);
  static const Color accentWarm = Color(0xFF2EC4B6);
  static const Color accentContainer = Color(0xFFE0F7F5);
  static const Color turquoise = Color(0xFF2EC4B6);
  static const Color teal = Color(0xFF2EC4B6);
  static const Color seafoam = Color(0xFF6FE3D8);
  static const Color aqua = Color(0xFF6FE3D8);
  static const Color coral = Color(0xFF0B5FA5);
  static const Color sand = Color(0xFFF4F8FC);
  static const Color sunset = Color(0xFF2EC4B6);

  // ============================================================
  // 3. SURFACE & BACKGROUND (Light Mode: #F4F8FC & #FFFFFF)
  // ============================================================
  static const Color background = Color(0xFFF4F8FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFE8F1F8);
  static const Color surfaceElevated = Color(0xFFFFFFFF);
  // High contrast text (> 4.5:1 on #FFFFFF and #F4F8FC)
  static const Color onSurface = Color(0xFF0F2537);
  static const Color onSurfaceVariant = Color(0xFF47627B);

  // ============================================================
  // 4. SURFACE & BACKGROUND (Dark Mode — Deep Ocean Night)
  // ============================================================
  static const Color backgroundDark = Color(0xFF061626);
  static const Color surfaceDark = Color(0xFF0C2238);
  static const Color surfaceVariantDark = Color(0xFF13304C);
  static const Color surfaceElevatedDark = Color(0xFF183A5A);
  // High contrast text (> 4.5:1 on Dark Surfaces)
  static const Color onSurfaceDark = Color(0xFFF4F8FC);
  static const Color onSurfaceVariantDark = Color(0xFFB8CDE0);

  // ============================================================
  // 5. SEMANTIC COLORS
  // ============================================================
  static const Color success = Color(0xFF16A34A);
  static const Color successContainer = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFD97706);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFD64545);
  static const Color errorContainer = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0B5FA5);

  // ============================================================
  // 6. REPORT STATUS COLORS
  // ============================================================
  static const Color statusDraft = Color(0xFF64748B);
  static const Color statusPending = Color(0xFFD97706);
  static const Color statusVerified = Color(0xFF16A34A);
  static const Color statusRejected = Color(0xFFD64545);
  static const Color statusExpired = Color(0xFF94A3B8);

  // ============================================================
  // 7. IUCN STATUS COLORS
  // ============================================================
  static const Color iucnEX = Color(0xFF000000);
  static const Color iucnEW = Color(0xFF334155);
  static const Color iucnCR = Color(0xFFD64545);
  static const Color iucnEN = Color(0xFFEA580C);
  static const Color iucnVU = Color(0xFFD97706);
  static const Color iucnNT = Color(0xFF0D9488);
  static const Color iucnLC = Color(0xFF16A34A);
  static const Color iucnDD = Color(0xFF64748B);
  static const Color iucnNE = Color(0xFF94A3B8);

  // ============================================================
  // 8. OCEAN GRADIENTS (Strictly Ocean Blue & Teal — No Purple/Pink)
  // ============================================================
  static const List<Color> oceanGradient = [
    Color(0xFF08376B),
    Color(0xFF0B5FA5),
  ];

  static const List<Color> tealGradient = [
    Color(0xFF0B5FA5),
    Color(0xFF2EC4B6),
  ];

  static const List<Color> sunsetGradient = [
    Color(0xFF08376B),
    Color(0xFF0B5FA5),
  ];

  static const List<Color> darkGradient = [
    Color(0xFF061626),
    Color(0xFF08376B),
    Color(0xFF0B5FA5),
  ];

  static const List<Color> heroGradient = [
    Color(0xFF08376B),
    Color(0xFF0B5FA5),
    Color(0xFF1378C7),
  ];

  // ============================================================
  // 9. BORDERS & GLASS
  // ============================================================
  static Color glassLight = Colors.white.withValues(alpha: 0.15);
  static Color glassDark = Colors.black.withValues(alpha: 0.25);
  static Color glassBorderLight = const Color(0xFFD6E4F0);
  static Color glassBorderDark = Colors.white.withValues(alpha: 0.12);

  // ============================================================
  // 10. STATIC HELPERS
  // ============================================================
  static Color getStatusColor(String status) {
    switch (status) {
      case 'draf':
        return statusDraft;
      case 'menunggu':
        return statusPending;
      case 'terverifikasi':
        return statusVerified;
      case 'ditolak':
        return statusRejected;
      case 'kedaluwarsa':
        return statusExpired;
      default:
        return statusDraft;
    }
  }

  static Color getIucnColor(String status) {
    switch (status) {
      case 'EX':
        return iucnEX;
      case 'EW':
        return iucnEW;
      case 'CR':
        return iucnCR;
      case 'EN':
        return iucnEN;
      case 'VU':
        return iucnVU;
      case 'NT':
        return iucnNT;
      case 'LC':
        return iucnLC;
      case 'DD':
        return iucnDD;
      case 'NE':
        return iucnNE;
      default:
        return iucnDD;
    }
  }
}
