import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/data/models/marine_weather_model.dart';

/// Kartu Informasi Cuaca & Gelombang Maritim Pesisir Bintan (REST API Open-Meteo)
class MarineWeatherCard extends ConsumerWidget {
  const MarineWeatherCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weatherAsync = ref.watch(bintanMarineWeatherProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return weatherAsync.when(
      data: (weather) => _buildContent(context, ref, weather, isDark),
      loading: () => _buildLoading(context, isDark),
      error: (_, __) => _buildError(context, ref, isDark),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    MarineWeatherModel weather,
    bool isDark,
  ) {
    final textColor = isDark ? AppColors.onSurfaceDark : AppColors.onSurface;
    final secondaryTextColor = isDark ? AppColors.onSurfaceVariantDark : AppColors.onSurfaceVariant;
    final cardBg = isDark
        ? AppColors.surfaceDark
        : Colors.white;
    final cardBorder = isDark
        ? AppColors.glassBorderDark
        : AppColors.primary.withValues(alpha: 0.15);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.pagePaddingH, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: cardBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Title & Badges
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0284C7), Color(0xFF0EA5E9)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.waves, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Kondisi Laut Bintan',
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: (weather.isLive ? AppColors.success : AppColors.warning)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: (weather.isLive ? AppColors.success : AppColors.warning)
                                  .withValues(alpha: 0.5),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: weather.isLive ? AppColors.success : AppColors.warning,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                weather.isLive ? 'REST API' : 'Lokal',
                                style: AppTextStyles.caption.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: weather.isLive ? AppColors.success : AppColors.warning,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pesisir Timur Bintan • 1.13° N, 104.45° E',
                      style: AppTextStyles.caption.copyWith(
                        color: secondaryTextColor,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              // Refresh Button
              IconButton(
                icon: const Icon(Icons.refresh_rounded, size: 20),
                tooltip: 'Perbarui Cuaca Maritim',
                color: AppColors.primary,
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  ref.invalidate(bintanMarineWeatherProvider);
                },
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 3 Metric Grid Cards
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  icon: Icons.water_rounded,
                  iconColor: const Color(0xFF0284C7),
                  title: 'Gelombang',
                  value: '${weather.waveHeight.toStringAsFixed(2)} m',
                  subtitle: weather.seaCondition.split(' ').first,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricItem(
                  icon: Icons.air_rounded,
                  iconColor: const Color(0xFF14B8A6),
                  title: 'Angin',
                  value: weather.windSpeed.toStringAsFixed(1),
                  subtitle: 'km/h',
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricItem(
                  icon: weather.weatherIcon,
                  iconColor: const Color(0xFFF59E0B),
                  title: 'Suhu',
                  value: '${weather.temperature.toStringAsFixed(1)}°C',
                  subtitle: weather.weatherDescription,
                  isDark: isDark,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Safety Recommendation Chip & Description
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: weather.statusColor.withValues(alpha: isDark ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: weather.statusColor.withValues(alpha: 0.4),
                width: 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(weather.statusIcon, color: weather.statusColor, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        weather.safetyRecommendation,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Update: ${_formatTime(weather.lastUpdated)} WIB • Sumber: Open-Meteo REST API',
                        style: AppTextStyles.caption.copyWith(
                          color: isDark ? Colors.white60 : Colors.black54,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05);
  }

  Widget _buildMetricItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String subtitle,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.surfaceVariantDark
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark
              ? AppColors.glassBorderDark
              : const Color(0xFFE2E8F0),
          width: 0.8,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(height: 6),
          Text(
            title,
            style: AppTextStyles.caption.copyWith(
              fontSize: 11,
              color: isDark ? AppColors.onSurfaceVariantDark : AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTextStyles.titleSmall.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTextStyles.caption.copyWith(
              fontSize: 10,
              color: isDark ? Colors.white60 : Colors.black54,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildLoading(BuildContext context, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.pagePaddingH, vertical: 8),
      height: 140,
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(
          color: isDark ? AppColors.glassBorderDark : AppColors.primary.withValues(alpha: 0.15),
        ),
      ),
      child: const Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text(
              'Menghubungkan ke REST API Cuaca Maritim Bintan...',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, WidgetRef ref, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.pagePaddingH, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, color: AppColors.error, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gagal Memuat Cuaca Maritim',
                  style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Periksa koneksi internet untuk data Open-Meteo live.',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(bintanMarineWeatherProvider),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
