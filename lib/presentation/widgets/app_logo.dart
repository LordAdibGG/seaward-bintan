import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:seaward/core/theme/app_colors.dart';

/// SeaWard Official Logo — Ocean Wave Crest Emblem + Plus Jakarta Sans Typography
class AppLogo extends StatelessWidget {
  final double size;
  final AppLogoVariant variant;
  final Color? color;

  const AppLogo({
    super.key,
    this.size = 56,
    this.variant = AppLogoVariant.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return switch (variant) {
      AppLogoVariant.icon => _IconLogo(size: size, color: color),
      AppLogoVariant.horizontal => _HorizontalLogo(size: size, color: color),
      AppLogoVariant.monochrome =>
        _IconLogo(size: size, color: color ?? Colors.white, mono: true),
    };
  }
}

enum AppLogoVariant { icon, horizontal, monochrome }

class _IconLogo extends StatelessWidget {
  final double size;
  final Color? color;
  final bool mono;

  const _IconLogo({required this.size, this.color, this.mono = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SeaWardWaveCrestPainter(
          primaryColor: mono ? (color ?? Colors.white) : (color ?? AppColors.primary),
          accentColor: AppColors.secondary,
          isMono: mono || color == Colors.white,
        ),
      ),
    );
  }
}

class _HorizontalLogo extends StatelessWidget {
  final double size;
  final Color? color;

  const _HorizontalLogo({required this.size, this.color});

  @override
  Widget build(BuildContext context) {
    final textColor = color ?? AppColors.primary;
    final isLightOnDark = textColor == Colors.white;
    final iconSize = size * 0.82;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: iconSize,
          height: iconSize,
          child: CustomPaint(
            painter: _SeaWardWaveCrestPainter(
              primaryColor: textColor,
              accentColor: AppColors.secondary,
              isMono: isLightOnDark,
            ),
          ),
        ),
        SizedBox(width: size * 0.2),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SeaWard',
              style: GoogleFonts.plusJakartaSans(
                fontSize: size * 0.44,
                fontWeight: FontWeight.w800,
                color: textColor,
                letterSpacing: -0.5,
                height: 1.05,
              ),
            ),
            Text(
              'Konservasi Laut Bintan',
              style: GoogleFonts.plusJakartaSans(
                fontSize: size * 0.19,
                fontWeight: FontWeight.w600,
                color: textColor.withValues(alpha: 0.78),
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Custom Painter for the SeaWard Ocean Wave Crest Emblem (matching the Design System)
class _SeaWardWaveCrestPainter extends CustomPainter {
  final Color primaryColor;
  final Color accentColor;
  final bool isMono;

  const _SeaWardWaveCrestPainter({
    required this.primaryColor,
    required this.accentColor,
    this.isMono = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final r = w * 0.46;

    canvas.save();
    final circleClip = Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
    canvas.clipPath(circleClip);

    // 1. Base Circle Background
    final bgPaint = Paint()
      ..shader = LinearGradient(
        colors: isMono
            ? [Colors.white, const Color(0xFFE3F2FD)]
            : [AppColors.primaryDark, AppColors.primary],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r));
    canvas.drawCircle(Offset(cx, cy), r, bgPaint);

    // 2. Sweeping Upper Wave Crest
    final wavePaint = Paint()
      ..color = isMono ? AppColors.primary : Colors.white
      ..style = PaintingStyle.fill;

    final crestPath = Path();
    crestPath.moveTo(0, h * 0.62);
    crestPath.cubicTo(
      w * 0.18,
      h * 0.22,
      w * 0.56,
      h * 0.14,
      w * 0.84,
      h * 0.34,
    );
    crestPath.cubicTo(
      w * 0.62,
      h * 0.28,
      w * 0.40,
      h * 0.42,
      w * 0.48,
      h * 0.62,
    );
    crestPath.cubicTo(
      w * 0.58,
      h * 0.78,
      w * 0.85,
      h * 0.72,
      w,
      h * 0.58,
    );
    crestPath.lineTo(w, h);
    crestPath.lineTo(0, h);
    crestPath.close();
    canvas.drawPath(crestPath, wavePaint);

    // 3. Secondary Accent Teal Wave Ribbon (#2EC4B6)
    final tealPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    final tealWave = Path();
    tealWave.moveTo(0, h * 0.78);
    tealWave.cubicTo(
      w * 0.28,
      h * 0.64,
      w * 0.58,
      h * 0.88,
      w,
      h * 0.70,
    );
    tealWave.lineTo(w, h);
    tealWave.lineTo(0, h);
    tealWave.close();
    canvas.drawPath(tealWave, tealPaint);

    canvas.restore();

    // 4. Crisp Outer Ring
    final borderPaint = Paint()
      ..color = isMono
          ? Colors.white.withValues(alpha: 0.45)
          : AppColors.primary.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035;
    canvas.drawCircle(Offset(cx, cy), r, borderPaint);
  }

  @override
  bool shouldRepaint(_SeaWardWaveCrestPainter oldDelegate) =>
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.isMono != isMono;
}
