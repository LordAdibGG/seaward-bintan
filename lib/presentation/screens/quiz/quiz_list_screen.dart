import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/data/models/quiz_model.dart';
import 'package:seaward/viewmodels/points_admin_viewmodel.dart';
import 'package:seaward/viewmodels/quiz_viewmodel.dart';

class QuizListScreen extends ConsumerStatefulWidget {
  const QuizListScreen({super.key});

  @override
  ConsumerState<QuizListScreen> createState() => _QuizListScreenState();
}

class _QuizListScreenState extends ConsumerState<QuizListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Set<String> _syncedRewardKeys = {};
  bool _isSyncingMissedRewards = false;
  bool _hasScheduledRewardSync = false;
  DateTime? _lastRewardSyncFailedAt;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    initializeDateFormatting('id_ID', null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(quizRepositoryProvider).seedInitialQuizzesIfEmpty();
    });
  }

  bool _isLevelCompleted(QuizLevelProgressModel p) {
    return p.isCompleted ||
        AppConstants.isQuizScorePassing(
          p.highestScore,
          AppConstants.quizQuestionsPerLevel,
        );
  }

  /// Menyinkronkan hadiah poin (+20/level) secara idempoten untuk level kuis
  /// yang sebelumnya diselesaikan saat offline atau sebelum server poin aktif.
  Future<void> _syncMissedQuizRewards(
    String userId,
    List<QuizLevelProgressModel> progressList, {
    bool forceRetry = false,
  }) async {
    if (userId == 'local_guest_user' || _isSyncingMissedRewards) return;
    if (!forceRetry &&
        _lastRewardSyncFailedAt != null &&
        DateTime.now().difference(_lastRewardSyncFailedAt!) <
            const Duration(seconds: 15)) {
      return;
    }

    final pendingLevels = progressList
        .where(
          (p) =>
              _isLevelCompleted(p) &&
              !_syncedRewardKeys.contains('$userId:lvl_${p.level}'),
        )
        .toList()
      ..sort((a, b) => a.level.compareTo(b.level));

    if (pendingLevels.isEmpty) return;

    _isSyncingMissedRewards = true;
    var totalPointsAdded = 0;
    var hadFailure = false;

    try {
      final pointsRepo = ref.read(pointsAdminRepositoryProvider);
      for (final progress in pendingLevels) {
        final key = '$userId:lvl_${progress.level}';
        final badgeTitle =
            AppConstants.quizLevelBadges[progress.level] ??
            'Level ${progress.level}';
        try {
          final result = await pointsRepo.claimActivityPointsDetailed(
            type: 'quiz_reward',
            amount: 20,
            reason:
                'Menyelesaikan Kuis Level ${progress.level} ($badgeTitle)',
            referenceId: 'quiz_lvl_${progress.level}',
          );
          _syncedRewardKeys.add(key);
          if (result.amountAdded > 0) {
            totalPointsAdded += result.amountAdded;
          }
        } catch (_) {
          hadFailure = true;
          break;
        }
      }

      if (hadFailure) {
        _lastRewardSyncFailedAt = DateTime.now();
      } else {
        _lastRewardSyncFailedAt = null;
      }

      if (!mounted) return;
      if (totalPointsAdded > 0) {
        ref.invalidate(currentUserProfileProvider);
        ref.invalidate(userPointSummaryProvider);
        ref.invalidate(adminStatsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.success,
            content: Text(
              'Sinkronisasi poin kuis selesai: +$totalPointsAdded poin tertunda ditambahkan!',
            ),
          ),
        );
      }
    } finally {
      _isSyncingMissedRewards = false;
    }
  }

  String _formatBadgeDate(DateTime date) {
    try {
      return DateFormat('d MMMM yyyy, HH:mm', 'id_ID').format(date);
    } catch (_) {
      return DateFormat('dd MMM yyyy, HH:mm').format(date);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openQuizLevel(QuizModel quiz, String userId) async {
    await context.push('/quiz/${quiz.id}', extra: quiz);
    if (!mounted) return;
    // Pastikan progres, lencana, dan saldo poin langsung diperbarui segera saat kembali dari kuis
    ref.invalidate(userQuizProgressProvider(userId));
    ref.invalidate(userQuizBadgesProvider(userId));
    ref.invalidate(currentUserProfileProvider);
    ref.invalidate(userPointSummaryProvider);
    ref.invalidate(adminStatsProvider);
  }

  void _showLockedLevelReason(BuildContext context, int level) {
    final prerequisiteLevel = level - 1;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.navy,
          content: Row(
            children: [
              const Icon(Icons.lock_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Level $level masih terkunci. Selesaikan Level $prerequisiteLevel terlebih dahulu (minimal ${AppConstants.quizMinPassingScore}/${AppConstants.quizQuestionsPerLevel} soal benar).',
                ),
              ),
            ],
          ),
        ),
      );
  }

  IconData _getBadgeIcon(int level) {
    switch (level) {
      case 1:
        return Icons.sailing;
      case 2:
        return Icons.explore;
      case 3:
        return Icons.eco;
      case 4:
        return Icons.bubble_chart;
      case 5:
        return Icons.psychology;
      case 6:
        return Icons.verified_user;
      case 7:
        return Icons.waves;
      case 8:
        return Icons.auto_awesome;
      case 9:
        return Icons.military_tech;
      case 10:
        return Icons.diamond;
      default:
        return Icons.emoji_events;
    }
  }

  @override
  Widget build(BuildContext context) {
    final levelsAsync = ref.watch(quizLevelsProvider);
    final userId = ref.watch(activeQuizUserIdProvider);

    final progressAsync = ref.watch(userQuizProgressProvider(userId));
    final badgesAsync = ref.watch(userQuizBadgesProvider(userId));

    final progressList = progressAsync.valueOrNull ?? const [];
    final badgesList = badgesAsync.valueOrNull ?? const [];

    final completedCount = progressList.where(_isLevelCompleted).length;
    final badgeCount = badgesList.length;

    final hasUnsyncedCompleted = userId != 'local_guest_user' &&
        progressList.any(
          (p) =>
              _isLevelCompleted(p) &&
              !_syncedRewardKeys.contains('$userId:lvl_${p.level}'),
        );
    if (hasUnsyncedCompleted &&
        !_isSyncingMissedRewards &&
        !_hasScheduledRewardSync) {
      _hasScheduledRewardSync = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _hasScheduledRewardSync = false;
        if (!mounted) return;
        _syncMissedQuizRewards(userId, progressList);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kuis Edukasi & Pencapaian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud_sync_outlined),
            tooltip: 'Sinkronkan ke Cloud Firestore',
            onPressed: () async {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Menyinkronkan 10 Level & 100 Soal ke Cloud Firestore...',
                  ),
                  duration: Duration(seconds: 2),
                ),
              );
              try {
                await ref
                    .read(quizRepositoryProvider)
                    .seedInitialQuizzesIfEmpty(force: true);
                _syncedRewardKeys.removeWhere((k) => k.startsWith('$userId:'));
                await _syncMissedQuizRewards(
                  userId,
                  progressList,
                  forceRetry: true,
                );
                ref.invalidate(quizLevelsProvider);
                ref.invalidate(userQuizProgressProvider(userId));
                ref.invalidate(userQuizBadgesProvider(userId));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Berhasil menyinkronkan kuis & poin ke server!',
                      ),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Status koneksi: $e'),
                      backgroundColor: AppColors.warning,
                    ),
                  );
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Riwayat Skor Kuis',
            onPressed: () => context.push('/quiz-history'),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primaryBlue,
          indicatorColor: AppColors.primaryBlue,
          tabs: [
            Tab(
              icon: const Icon(Icons.format_list_numbered),
              text:
                  '10 Level Kuis ($completedCount/${AppConstants.quizTotalLevels})',
            ),
            Tab(
              icon: const Icon(Icons.military_tech),
              text:
                  'Koleksi Lencana ($badgeCount/${AppConstants.quizTotalLevels})',
            ),
          ],
        ),
      ),
      body: levelsAsync.when(
        loading: () => const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Memuat daftar level kuis edukasi...'),
            ],
          ),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 52,
                  color: AppColors.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Gagal Memuat Daftar Level',
                  style: AppTextStyles.headlineSmall.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  err.toString(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => ref.invalidate(quizLevelsProvider),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Muat Ulang'),
                ),
              ],
            ),
          ),
        ),
        data: (levels) {
          if (levels.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.quiz_outlined,
                      size: 56,
                      color: AppColors.statusDraft,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Belum Ada Level Kuis',
                      style: AppTextStyles.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Data kuis edukasi belum tersedia saat ini.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: () => ref.invalidate(quizLevelsProvider),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Muat Ulang'),
                    ),
                  ],
                ),
              ),
            );
          }

          return SafeArea(
            top: false,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildLevelsTab(
                  context: context,
                  levels: levels,
                  progressList: progressList,
                  completedCount: completedCount,
                  userId: userId,
                ),
                _buildBadgesTab(
                  context: context,
                  levels: levels,
                  badgesList: badgesList,
                  badgeCount: badgeCount,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLevelsTab({
    required BuildContext context,
    required List<QuizModel> levels,
    required List<QuizLevelProgressModel> progressList,
    required int completedCount,
    required String userId,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView(
      padding: AppSpacing.pageScrollPadding(context),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryDark, AppColors.primaryBlue],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryBlue.withValues(alpha: 0.25),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Progres Petualangan Laut',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$completedCount dari ${AppConstants.quizTotalLevels} Level',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Selesaikan setiap level (minimal ${AppConstants.quizMinPassingScore}/${AppConstants.quizQuestionsPerLevel} soal benar atau ${AppConstants.quizMinPassingPercentage}%) untuk membuka level berikutnya dan meraih lencana kehormatan!',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: completedCount / AppConstants.quizTotalLevels,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.25),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.teal,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        ...levels.map((quiz) {
          final level = quiz.level;
          final currentProgress = progressList.firstWhere(
            (p) => p.level == level,
            orElse: () => QuizLevelProgressModel(userId: userId, level: level),
          );

          final highestScore = currentProgress.highestScore;
          final isCompleted = currentProgress.isCompleted ||
              AppConstants.isQuizScorePassing(
                highestScore,
                AppConstants.quizQuestionsPerLevel,
              );
          final isUnlocked =
              QuizLevelUnlockResolver.isLevelUnlocked(level, progressList);

          final badgeTitle =
              AppConstants.quizLevelBadges[level] ?? quiz.badgeTitle;

          // Konfigurasi status visual tegas: Selesai / Terbuka / Terkunci
          final Color statusColor;
          final Color statusBgColor;
          final IconData statusIcon;
          final String statusLabel;

          if (isCompleted) {
            statusColor = AppColors.success;
            statusBgColor = isDark
                ? const Color(0xFF064E3B)
                : AppColors.successContainer;
            statusIcon = Icons.check_circle;
            statusLabel =
                'Selesai ($highestScore/${AppConstants.quizQuestionsPerLevel})';
          } else if (isUnlocked) {
            statusColor = AppColors.primaryBlue;
            statusBgColor = isDark
                ? const Color(0xFF1E3A5F)
                : AppColors.primaryContainer;
            statusIcon = Icons.lock_open;
            statusLabel = highestScore > 0
                ? 'Terbuka • Skor Terbaik $highestScore/${AppConstants.quizQuestionsPerLevel}'
                : 'Terbuka';
          } else {
            statusColor = AppColors.statusDraft;
            statusBgColor =
                isDark ? const Color(0xFF334155) : Colors.grey[200]!;
            statusIcon = Icons.lock;
            statusLabel = 'Terkunci';
          }

          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            elevation: isCompleted ? 3 : (isUnlocked ? 2 : 0),
            color: isDark
                ? (isUnlocked
                    ? const Color(0xFF1E293B)
                    : const Color(0xFF0F172A))
                : (isUnlocked ? Colors.white : Colors.grey[100]),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: isCompleted
                    ? AppColors.success
                    : (isUnlocked
                        ? AppColors.primaryBlue.withValues(alpha: 0.35)
                        : (isDark
                            ? const Color(0xFF334155)
                            : Colors.grey[300]!)),
                width: isCompleted ? 1.8 : 1,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                if (isUnlocked) {
                  _openQuizLevel(quiz, userId);
                } else {
                  _showLockedLevelReason(context, level);
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: isCompleted
                                ? AppColors.success
                                : (isUnlocked
                                    ? AppColors.primaryBlue
                                        .withValues(alpha: 0.14)
                                    : (isDark
                                        ? const Color(0xFF334155)
                                        : Colors.grey[300])),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isCompleted
                                ? Icons.check_circle
                                : (isUnlocked
                                    ? _getBadgeIcon(level)
                                    : Icons.lock),
                            color: isCompleted
                                ? Colors.white
                                : (isUnlocked
                                    ? AppColors.primaryBlue
                                    : Colors.grey[600]),
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Level $level',
                                    style: AppTextStyles.titleMedium.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: isUnlocked
                                          ? (isDark
                                              ? Colors.white
                                              : AppColors.navy)
                                          : (isDark
                                              ? Colors.white60
                                              : Colors.grey[600]),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusBgColor,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color:
                                            statusColor.withValues(alpha: 0.5),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          statusIcon,
                                          size: 13,
                                          color: statusColor,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          statusLabel,
                                          style: TextStyle(
                                            color: statusColor,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Lencana: $badgeTitle',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isCompleted
                                      ? AppColors.success
                                      : (isUnlocked
                                          ? AppColors.secondaryDark
                                          : AppColors.statusDraft),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                quiz.deskripsi,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isUnlocked
                                      ? (isDark
                                          ? Colors.white70
                                          : Colors.grey[700])
                                      : (isDark
                                          ? Colors.white38
                                          : Colors.grey[500]),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    if (isUnlocked)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: isCompleted
                                ? AppColors.success
                                : AppColors.primaryBlue,
                          ),
                          onPressed: () => _openQuizLevel(quiz, userId),
                          icon: Icon(
                            isCompleted ? Icons.replay : Icons.play_arrow,
                          ),
                          label: Text(
                            isCompleted
                                ? 'Mainkan Lagi (Selesai)'
                                : (highestScore > 0
                                    ? 'Lanjutkan Level $level'
                                    : 'Mulai Level $level'),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor:
                                isDark ? Colors.white70 : Colors.grey[700],
                            side: BorderSide(
                              color: isDark
                                  ? const Color(0xFF475569)
                                  : Colors.grey[350] ?? Colors.grey,
                            ),
                          ),
                          onPressed: () =>
                              _showLockedLevelReason(context, level),
                          icon: const Icon(Icons.lock_outline, size: 16),
                          label: Text(
                            'Selesaikan Level ${level - 1} dulu',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildBadgesTab({
    required BuildContext context,
    required List<QuizModel> levels,
    required List<QuizBadgeModel> badgesList,
    required int badgeCount,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView(
      padding: AppSpacing.pageScrollPadding(context),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryDark, AppColors.primaryBlue],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 30,
                backgroundColor: Colors.white24,
                child: Icon(Icons.emoji_events, size: 34, color: Colors.white),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Piala & Lencana Kehormatan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$badgeCount dari ${AppConstants.quizTotalLevels} Lencana Terkumpul',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Selesaikan setiap level kuis dengan skor minimal ${AppConstants.quizMinPassingPercentage}% untuk membuka lencana pelindung samudera.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 11,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        ...levels.map((quiz) {
          final level = quiz.level;
          final title = AppConstants.quizLevelBadges[level] ?? quiz.badgeTitle;
          final desc =
              AppConstants.quizLevelDescriptions[level] ?? quiz.deskripsi;
          final badgeMatch = badgesList.where((b) => b.level == level);
          final isUnlocked =
              badgeMatch.isNotEmpty && badgeMatch.first.isUnlocked;
          final unlockedDate =
              isUnlocked ? badgeMatch.first.unlockedAt : null;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: isUnlocked ? 2 : 0,
            color: isDark
                ? (isUnlocked
                    ? const Color(0xFF1E293B)
                    : const Color(0xFF0F172A))
                : (isUnlocked ? Colors.white : Colors.grey[100]),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: isUnlocked
                    ? AppColors.success
                    : (isDark ? const Color(0xFF334155) : Colors.grey[300]!),
                width: isUnlocked ? 1.5 : 1,
              ),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isUnlocked
                      ? AppColors.success
                      : (isDark ? const Color(0xFF334155) : Colors.grey[300]),
                ),
                child: Icon(
                  isUnlocked ? _getBadgeIcon(level) : Icons.lock,
                  color: isUnlocked ? Colors.white : Colors.grey[600],
                  size: 24,
                ),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: isUnlocked
                            ? (isDark ? Colors.white : AppColors.navy)
                            : (isDark ? Colors.white60 : Colors.grey[700]),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isUnlocked
                          ? AppColors.successContainer
                          : (isDark
                              ? const Color(0xFF334155)
                              : Colors.grey[200]),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Level $level',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isUnlocked
                            ? AppColors.success
                            : Colors.grey[600],
                      ),
                    ),
                  ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      desc,
                      style: TextStyle(
                        fontSize: 12,
                        color: isUnlocked
                            ? (isDark ? Colors.white70 : Colors.grey[700])
                            : (isDark ? Colors.white38 : Colors.grey[500]),
                      ),
                    ),
                    if (isUnlocked && unlockedDate != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Diraih pada: ${_formatBadgeDate(unlockedDate)} WIB',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.success,
                          ),
                        ),
                      )
                    else if (!isUnlocked)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Terkunci • Selesaikan Level $level terlebih dahulu',
                          style: TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
