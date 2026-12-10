import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/presentation/widgets/app_logo.dart';

/// Animated Splash Screen
/// - Gradient background
/// - Logo fade + scale animation
/// - Wave particles animation
/// - Auto-redirects after 2.5s
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _waveController;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;
  late Animation<double> _slideAnim;
  late Animation<double> _waveAnim;

  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    _fadeAnim = CurvedAnimation(
      parent: _logoController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
    );

    _scaleAnim = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.7, curve: Curves.elasticOut),
      ),
    );

    _slideAnim = Tween<double>(begin: 30, end: 0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
      ),
    );

    _waveAnim = CurvedAnimation(
      parent: _waveController,
      curve: Curves.linear,
    );

    // Start logo animation
    _logoController.forward();

    // Navigate after delay
    Future.delayed(const Duration(milliseconds: 2800), _navigate);
  }

  Future<void> _navigate() async {
    if (!mounted) return;
    // Tunggu emisi pertama authStateStream agar tidak salah rute ke /login saat cold start lambat
    final authUser = await ref
        .read(authStateStreamProvider.future)
        .timeout(const Duration(seconds: 4), onTimeout: () => null);
    if (!mounted) return;

    if (authUser != null) {
      try {
        final profile = await ref
            .read(currentUserProfileProvider.future)
            .timeout(const Duration(seconds: 5));
        if (!mounted) return;
        if (profile != null && !profile.isActive) {
          context.go('/login');
          return;
        }
        if (profile?.isAdmin == true) {
          context.go('/admin/dashboard');
          return;
        }
      } catch (_) {}
      if (!mounted) return;
      context.go('/home');
    } else {
      context.go('/login');
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: AppColors.heroGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            // Animated wave background
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _waveAnim,
                builder: (context, _) => CustomPaint(
                  painter: _WavePainter(_waveAnim.value),
                ),
              ),
            ),

            // Bubble particles
            ...List.generate(8, (i) => _buildBubble(i, size)),

            // Main content
            SafeArea(
              child: Center(
                child: AnimatedBuilder(
                  animation: _logoController,
                  builder: (context, _) => Opacity(
                    opacity: _fadeAnim.value,
                    child: Transform.translate(
                      offset: Offset(0, _slideAnim.value),
                      child: Transform.scale(
                        scale: _scaleAnim.value,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Logo with attractive glassmorphic ring and shadow
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.15),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: const AppLogo(
                                size: 100,
                                variant: AppLogoVariant.monochrome,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 24),

                            // App name
                            Text(
                              'SeaWard',
                              style: AppTextStyles.displayMedium.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Konservasi Biota Laut Bintan',
                              style: AppTextStyles.bodyLarge.copyWith(
                                color: Colors.white.withValues(alpha: 0.8),
                                letterSpacing: 0.5,
                              ),
                            ),

                            const SizedBox(height: 56),

                            // Loading indicator
                            SizedBox(
                              width: 120,
                              child: LinearProgressIndicator(
                                backgroundColor: Colors.white.withValues(alpha: 0.2),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white.withValues(alpha: 0.9),
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Memuat...',
                              style: AppTextStyles.caption.copyWith(
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Bottom version label
            Positioned(
              bottom: 24 + MediaQuery.of(context).padding.bottom,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  'v1.0.0 • Pulau Bintan',
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBubble(int index, Size size) {
    final random = Random(index * 7);
    final x = random.nextDouble() * size.width;
    final y = random.nextDouble() * size.height;
    final r = 4.0 + random.nextDouble() * 12;
    final opacity = 0.05 + random.nextDouble() * 0.12;

    return Positioned(
      left: x,
      top: y,
      child: AnimatedBuilder(
        animation: _waveController,
        builder: (context, _) {
          final offset = sin(_waveController.value * 2 * pi + index) * 8;
          return Transform.translate(
            offset: Offset(0, offset),
            child: Container(
              width: r * 2,
              height: r * 2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: opacity),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double progress;
  _WavePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..style = PaintingStyle.fill;

    final paint2 = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..style = PaintingStyle.fill;

    _drawWave(canvas, size, paint, 0.6, 1.0, progress);
    _drawWave(canvas, size, paint2, 0.65, 1.2, progress + 0.5);
  }

  void _drawWave(Canvas canvas, Size size, Paint paint, double heightFraction,
      double freq, double offset) {
    final path = Path();
    final h = size.height * heightFraction;
    path.moveTo(0, h);

    for (double x = 0; x <= size.width; x++) {
      final y = h + sin((x / size.width * freq * 2 * pi) + offset * 2 * pi) * 20;
      path.lineTo(x, y);
    }

    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.progress != progress;
}
