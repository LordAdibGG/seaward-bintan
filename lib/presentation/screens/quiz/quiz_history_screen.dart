import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/data/models/quiz_model.dart';

class QuizHistoryScreen extends ConsumerWidget {
  const QuizHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateStreamProvider);
    final user = authState.valueOrNull;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Riwayat Kuis')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 64, color: AppColors.statusDraft),
              const SizedBox(height: 16),
              Text(
                'Silakan login untuk melihat riwayat kuis.',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.push('/login'),
                child: const Text('Login'),
              ),
            ],
          ),
        ),
      );
    }

    final quizRepo = ref.watch(quizRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Kuis'),
      ),
      body: StreamBuilder<List<QuizResultModel>>(
        stream: quizRepo.getUserHistory(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: AppColors.error),
                    const SizedBox(height: 16),
                    Text(
                      'Gagal memuat riwayat kuis: ${snapshot.error}',
                      style: AppTextStyles.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          final results = snapshot.data ?? [];

          if (results.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.quiz_outlined, size: 64, color: AppColors.statusDraft),
                    const SizedBox(height: 16),
                    Text(
                      'Belum Ada Riwayat Kuis',
                      style: AppTextStyles.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Uji pengetahuan Anda tentang biota laut Pulau Bintan dengan menyelesaikan kuis edukasi.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Mulai Kuis'),
                    ),
                  ],
                ),
              ),
            );
          }

          String formatHistoryDate(DateTime date) {
            try {
              return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(date);
            } catch (_) {
              return DateFormat('dd MMM yyyy, HH:mm').format(date);
            }
          }

          return SafeArea(
            top: false,
            child: ListView.separated(
              padding: AppSpacing.pageScrollPadding(context),
            itemCount: results.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final result = results[index];
              final percent = result.percentage.round();

              Color badgeColor;
              if (percent >= 80) {
                badgeColor = AppColors.success;
              } else if (percent >= 60) {
                badgeColor = AppColors.warning;
              } else {
                badgeColor = AppColors.error;
              }

              return Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.surfaceVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '$percent%',
                            style: AppTextStyles.titleMedium.copyWith(
                              color: badgeColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              result.judulKuis ?? 'Kuis Biota Laut',
                              style: AppTextStyles.titleSmall.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Benar ${result.skor} dari ${result.totalSoal} soal',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formatHistoryDate(result.waktuSelesai),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.statusDraft,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        percent >= AppConstants.quizMinPassingPercentage
                            ? Icons.check_circle
                            : Icons.replay,
                        color: badgeColor,
                      ),
                    ],
                  ),
                ),
              );
            },
            ),
          );
        },
      ),
    );
  }
}
