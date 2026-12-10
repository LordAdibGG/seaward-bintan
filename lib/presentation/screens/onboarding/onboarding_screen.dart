import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/presentation/widgets/app_logo.dart';
import 'package:seaward/presentation/widgets/sw_button.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardSlide> _slides = [
    _OnboardSlide(
      icon: Icons.water_rounded,
      iconColor: AppColors.primary,
      title: 'Kenali Biota Laut Langka Bintan',
      description:
          'Jelajahi 14 spesies satwa dan flora laut dilindungi di perairan Bintan — dari Duyung, Penyu Sisik, hingga Karang Biru.',
    ),
    _OnboardSlide(
      icon: Icons.add_a_photo_rounded,
      iconColor: AppColors.secondary,
      title: 'Laporkan Perjumpaan Secara Cepat',
      description:
          'Temukan satwa langka terdampar atau terluka? Ambil foto dan laporkan langsung dengan koordinat otomatis untuk ditindaklanjuti BPSPL.',
    ),
    _OnboardSlide(
      icon: Icons.military_tech_rounded,
      iconColor: AppColors.accent,
      title: 'Tantang Wawasanmu di Kuis Laut',
      description:
          'Taklukkan 10 level kuis ilmiah, jawab 100 soal pengetahuan konservasi, dan raih 10 lencana gelar Penjaga Samudra!',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNext() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      context.go('/login');
    }
  }

  void _onSkip() {
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar: Logo + Lewati button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const AppLogo(size: 36, variant: AppLogoVariant.icon),
                  TextButton(
                    onPressed: _onSkip,
                    child: Text(
                      'Lewati',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // PageView Slider
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Illustration Circle
                        Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                slide.iconColor.withValues(alpha: 0.15),
                                slide.iconColor.withValues(alpha: 0.05),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            border: Border.all(
                              color: slide.iconColor.withValues(alpha: 0.3),
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            slide.icon,
                            size: 80,
                            color: slide.iconColor,
                          ),
                        ),
                        const SizedBox(height: 40),

                        // Title
                        Text(
                          slide.title,
                          style: AppTextStyles.titleLarge.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),

                        // Description
                        Text(
                          slide.description,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                            height: 1.6,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom controls: Dots indicator + Lanjut/Mulai button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                children: [
                  // Dot indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (index) {
                      final isSelected = _currentPage == index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isSelected ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.primary.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),

                  // Button
                  SwButton(
                    label: _currentPage == _slides.length - 1
                        ? 'Mulai Sekarang'
                        : 'Lanjut',
                    onPressed: _onNext,
                    icon: _currentPage == _slides.length - 1
                        ? Icons.rocket_launch_rounded
                        : Icons.arrow_forward_rounded,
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

class _OnboardSlide {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;

  _OnboardSlide({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
  });
}
