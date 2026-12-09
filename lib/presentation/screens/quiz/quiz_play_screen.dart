import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/data/models/quiz_model.dart';
import 'package:seaward/viewmodels/quiz_viewmodel.dart';

class QuizPlayScreen extends ConsumerStatefulWidget {
  final QuizModel? quiz;
  final String? quizId;

  const QuizPlayScreen({
    super.key,
    this.quiz,
    this.quizId,
  });

  @override
  ConsumerState<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends ConsumerState<QuizPlayScreen> {
  String get _effectiveQuizId =>
      (widget.quiz?.id.isNotEmpty == true ? widget.quiz!.id : widget.quizId) ??
      '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeQuizSession();
    });
  }

  @override
  void didUpdateWidget(covariant QuizPlayScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldId = oldWidget.quiz?.id ?? oldWidget.quizId ?? '';
    if (oldId != _effectiveQuizId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initializeQuizSession();
      });
    }
  }

  void _initializeQuizSession({bool shuffle = false}) {
    if (!mounted) return;
    final notifier = ref.read(quizPlayViewModelProvider.notifier);
    if (widget.quiz != null) {
      notifier.startQuiz(
        widget.quiz!,
        shuffle: shuffle,
        shuffleOptions: true,
      );
    } else if (_effectiveQuizId.isNotEmpty) {
      notifier.startQuizById(
        _effectiveQuizId,
        shuffle: shuffle,
        shuffleOptions: true,
      );
    }
  }

  void _refreshProgressProviders(String userId) {
    ref.invalidate(userQuizProgressProvider(userId));
    ref.invalidate(userQuizBadgesProvider(userId));
  }

  void _returnToLevelList(String userId) {
    _refreshProgressProviders(userId);
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go('/quizzes');
    }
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
    final quizState = ref.watch(quizPlayViewModelProvider);
    final userId = ref.watch(activeQuizUserIdProvider);
    final progressAsync = ref.watch(userQuizProgressProvider(userId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 1. State Loading
    if (quizState.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Memuat Soal Kuis')),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Menyiapkan soal edukasi biota laut...'),
            ],
          ),
        ),
      );
    }

    // 2. State Error
    if (quizState.errorMessage != null && !quizState.isQuizCompleted) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Kuis Edukasi'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _returnToLevelList(userId),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 56,
                  color: AppColors.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Gagal Memuat Kuis',
                  style: AppTextStyles.headlineSmall.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  quizState.errorMessage!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => _initializeQuizSession(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Muat Ulang'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => _returnToLevelList(userId),
                  child: const Text('Kembali ke Daftar Level'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final activeQuiz = quizState.currentQuiz ?? widget.quiz;

    // 3. Proteksi apabila pengguna membuka URL level terkunci secara langsung (mis. di Web)
    if (activeQuiz != null &&
        activeQuiz.level > 1 &&
        !quizState.isQuizCompleted &&
        progressAsync.hasValue) {
      final progressList = progressAsync.valueOrNull ?? const [];
      final unlocked = QuizLevelUnlockResolver.isLevelUnlocked(
        activeQuiz.level,
        progressList,
      );
      if (!unlocked) {
        return Scaffold(
          appBar: AppBar(
            title: Text('Level ${activeQuiz.level} Terkunci'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => _returnToLevelList(userId),
            ),
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock_outline,
                    size: 64,
                    color: AppColors.statusDraft,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Level ${activeQuiz.level} Masih Terkunci',
                    style: AppTextStyles.headlineSmall.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Selesaikan Level ${activeQuiz.level - 1} terlebih dahulu (minimal ${AppConstants.quizMinPassingScore} dari ${AppConstants.quizQuestionsPerLevel} soal benar) untuk membuka level ini.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => _returnToLevelList(userId),
                    icon: const Icon(Icons.list),
                    label: const Text('Kembali ke Daftar Level'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }

    // 4. Layar Hasil Akhir Kuis
    if (quizState.isQuizCompleted && activeQuiz != null) {
      return _buildCompletedView(
        context: context,
        quizState: quizState,
        activeQuiz: activeQuiz,
        userId: userId,
        isDark: isDark,
      );
    }

    // 5. State Data Kosong
    final question = quizState.currentQuestion;
    if (activeQuiz == null || question == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Kuis Edukasi'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _returnToLevelList(userId),
          ),
        ),
        body: Center(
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
                const Text('Belum ada soal yang tersedia untuk level ini.'),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => _returnToLevelList(userId),
                  child: const Text('Kembali ke Daftar Level'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // 6. Layar Pengerjaan Soal Aktif
    final currentNum = quizState.currentQuestionIndex + 1;
    final totalNum = quizState.questions.length;
    final progressValue = totalNum > 0 ? currentNum / totalNum : 0.0;
    final level = activeQuiz.level;
    final badgeTitle =
        AppConstants.quizLevelBadges[level] ?? activeQuiz.badgeTitle;
    final isSubmitted = quizState.isAnswerSubmitted;
    final isAnsweredRight = quizState.isCurrentAnswerCorrect ?? false;
    final correctOption = question.correctOption;

    return Scaffold(
      appBar: AppBar(
        title: Text('Level $level • Soal ke-$currentNum dari $totalNum'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => _returnToLevelList(userId),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: LinearProgressIndicator(
            value: progressValue,
            minHeight: 6,
            backgroundColor: AppColors.surfaceVariant,
            valueColor: const AlwaysStoppedAnimation(AppColors.primaryBlue),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: AppSpacing.pageScrollPadding(
            context,
            horizontal: 20,
            top: 20,
          ),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Baris indikator progres & skor berjalan
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Soal ke-$currentNum dari $totalNum • $badgeTitle',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.teal.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Skor: ${quizState.score}/$totalNum',
                    style: const TextStyle(
                      color: AppColors.secondaryDark,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Kotak Pertanyaan
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color:
                    isDark ? const Color(0xFF1E293B) : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.primaryBlue.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pertanyaan $currentNum',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    question.pertanyaan,
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AppColors.navy,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Daftar Opsi Jawaban Single-Select (RadioListTile berbasis option.id)
            // Indikator benar/salah HANYA ditampilkan setelah pengguna menekan "Kunci Jawaban".
            ...question.opsi.asMap().entries.map((entry) {
              final displayIdx = entry.key;
              final option = entry.value;
              final optionLetter = String.fromCharCode(65 + displayIdx);
              final isSelected = quizState.selectedOptionId == option.id;

              Color borderColor =
                  isDark ? const Color(0xFF334155) : Colors.grey[300]!;
              Color tileBgColor =
                  isDark ? const Color(0xFF1E293B) : Colors.white;
              Widget? trailingIcon;

              if (isSubmitted) {
                if (option.isCorrect) {
                  borderColor = AppColors.success;
                  tileBgColor = AppColors.success.withValues(alpha: 0.12);
                  trailingIcon = const Icon(
                    Icons.check_circle,
                    color: AppColors.success,
                  );
                } else if (isSelected) {
                  borderColor = AppColors.error;
                  tileBgColor = AppColors.error.withValues(alpha: 0.12);
                  trailingIcon = const Icon(
                    Icons.cancel,
                    color: AppColors.error,
                  );
                }
              } else if (isSelected) {
                borderColor = AppColors.primaryBlue;
                tileBgColor = AppColors.primaryBlue.withValues(alpha: 0.08);
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  decoration: BoxDecoration(
                    color: tileBgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor, width: 1.8),
                  ),
                  child: RadioListTile<String>(
                    key: ValueKey('opt_${question.id}_${option.id}'),
                    value: option.id,
                    // ignore: deprecated_member_use
                    groupValue: quizState.selectedOptionId,
                    // ignore: deprecated_member_use
                    onChanged: isSubmitted
                        ? null
                        : (String? chosenId) {
                            if (chosenId != null) {
                              ref
                                  .read(quizPlayViewModelProvider.notifier)
                                  .selectOption(chosenId);
                            }
                          },
                    activeColor: isSubmitted
                        ? (option.isCorrect
                            ? AppColors.success
                            : AppColors.error)
                        : AppColors.primaryBlue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    secondary: trailingIcon,
                    title: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$optionLetter. ',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : AppColors.navy,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            option.text,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: isDark ? Colors.white : AppColors.navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),

            // Kotak Feedback & Penjelasan Materi (HANYA tampil setelah jawaban dikunci)
            if (isSubmitted) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isAnsweredRight
                      ? (isDark
                          ? const Color(0xFF064E3B)
                          : AppColors.successContainer)
                      : (isDark
                          ? const Color(0xFF450A0A)
                          : AppColors.errorContainer),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isAnsweredRight
                        ? AppColors.success
                        : AppColors.error,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isAnsweredRight ? Icons.check_circle : Icons.cancel,
                          color: isAnsweredRight
                              ? AppColors.success
                              : AppColors.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isAnsweredRight
                                ? 'Jawaban Benar!'
                                : 'Jawaban Salah',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: isAnsweredRight
                                  ? (isDark
                                      ? const Color(0xFF6EE7B7)
                                      : Colors.green[900])
                                  : (isDark
                                      ? const Color(0xFFFCA5A5)
                                      : Colors.red[900]),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (!isAnsweredRight && correctOption != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.black.withValues(alpha: 0.25)
                              : Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Jawaban yang benar: ${correctOption.text}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: isDark
                                ? const Color(0xFF6EE7B7)
                                : AppColors.success,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      'Penjelasan Materi:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: isDark ? Colors.white : AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      question.penjelasan,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white70 : Colors.grey[900],
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (quizState.errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                quizState.errorMessage!,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ],
            const SizedBox(height: 20),

            // Tombol Kunci Jawaban / Lanjut Soal Berikutnya
            if (!isSubmitted)
              FilledButton.icon(
                onPressed: quizState.selectedOptionId != null
                    ? () {
                        ref
                            .read(quizPlayViewModelProvider.notifier)
                            .submitAnswer();
                      }
                    : null,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.check),
                label: const Text('Kunci Jawaban'),
              )
            else
              FilledButton.icon(
                onPressed: quizState.isSavingProgress
                    ? null
                    : () async {
                        await ref
                            .read(quizPlayViewModelProvider.notifier)
                            .nextQuestion(userId);
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: quizState.isSavingProgress
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        currentNum == totalNum
                            ? Icons.emoji_events_outlined
                            : Icons.arrow_forward,
                      ),
                label: Text(
                  quizState.isSavingProgress
                      ? 'Menyimpan Progres...'
                      : (currentNum == totalNum
                          ? 'Selesaikan & Lihat Hasil Level $level'
                          : 'Soal Berikutnya'),
                ),
              ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildCompletedView({
    required BuildContext context,
    required QuizPlayState quizState,
    required QuizModel activeQuiz,
    required String userId,
    required bool isDark,
  }) {
    final total = quizState.questions.length;
    final score = quizState.score;
    final isPassed = quizState.isLevelPassed;
    final isPerfect = quizState.isPerfectScore;
    final percentage = total > 0 ? ((score * 100) / total).round() : 0;
    final level = activeQuiz.level;
    final badgeTitle =
        AppConstants.quizLevelBadges[level] ?? activeQuiz.badgeTitle;

    return Scaffold(
      appBar: AppBar(
        title: Text('Hasil Akhir Level $level'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => _returnToLevelList(userId),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: AppSpacing.pageScrollPadding(
            context,
            horizontal: 24,
            top: 24,
          ),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: isPassed
                    ? const LinearGradient(
                        colors: [AppColors.primaryDark, AppColors.primaryBlue],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : LinearGradient(
                        colors: [
                          isDark
                              ? const Color(0xFF1E293B)
                              : AppColors.surfaceVariant,
                          isDark
                              ? const Color(0xFF0F172A)
                              : Colors.grey[200]!,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  if (isPassed)
                    BoxShadow(
                      color: AppColors.primaryBlue.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                ],
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor:
                        isPassed ? Colors.white : AppColors.warningContainer,
                    child: Icon(
                      isPassed ? _getBadgeIcon(level) : Icons.replay,
                      size: 44,
                      color:
                          isPassed ? AppColors.primaryBlue : AppColors.warning,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isPerfect
                        ? 'SEMPURNA! LEVEL $level SELESAI'
                        : (isPassed
                            ? 'SELAMAT! LEVEL $level SELESAI'
                            : 'LEVEL $level BELUM LULUS'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isPassed
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Skor Akhir: $score dari $total Soal ($percentage%)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isPassed
                          ? Colors.white.withValues(alpha: 0.95)
                          : AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (isPassed) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.military_tech,
                            color: AppColors.warning,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Gelar & Lencana Terbuka:',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                badgeTitle,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      level < AppConstants.quizTotalLevels
                          ? 'Progres berhasil disimpan! Level ${level + 1} kini telah terbuka.'
                          : 'Luar biasa! Anda telah menuntaskan seluruh 10 Level Kuis Edukasi SeaWard!',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ] else ...[
                    Text(
                      'Skor minimum untuk menyelesaikan Level $level dan membuka Level ${level < AppConstants.quizTotalLevels ? level + 1 : level} adalah ${AppConstants.quizMinPassingScore} dari $total soal benar (${AppConstants.quizMinPassingPercentage}%).',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white70 : Colors.grey[800],
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (isPassed) ...[
              if (level < AppConstants.quizTotalLevels)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () async {
                    _refreshProgressProviders(userId);
                    final levels =
                        await ref.read(quizRepositoryProvider).getLevels();
                    final next = levels.where((l) => l.level == level + 1);
                    if (next.isNotEmpty && context.mounted) {
                      context.pushReplacement(
                        '/quiz/${next.first.id}',
                        extra: next.first,
                      );
                    } else if (context.mounted) {
                      _returnToLevelList(userId);
                    }
                  },
                  icon: const Icon(Icons.arrow_forward),
                  label: Text('Lanjut ke Level ${level + 1}'),
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _returnToLevelList(userId),
                icon: const Icon(Icons.list),
                label: const Text('Kembali ke Daftar Level'),
              ),
            ] else ...[
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.warning,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => _initializeQuizSession(shuffle: true),
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi (Acak Soal & Opsi)'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _returnToLevelList(userId),
                icon: const Icon(Icons.list),
                label: const Text('Kembali ke Daftar Level'),
              ),
            ],
            const SizedBox(height: 24),

            Text(
              'Tinjauan & Pembahasan Soal',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Ringkasan jawaban Anda beserta penjelasan materi ilmiah:',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),

            ...quizState.questions.asMap().entries.map((entry) {
              final idx = entry.key;
              final q = entry.value;
              final chosenOptionId =
                  quizState.userAnswersByQuestionId[q.id];
              final chosenOption = q.findOptionById(chosenOptionId);
              final rightOption = q.correctOption;
              final isUserCorrect =
                  QuizPlayViewModel.evaluateChoice(q, chosenOptionId);

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isUserCorrect
                        ? AppColors.success.withValues(alpha: 0.6)
                        : AppColors.error.withValues(alpha: 0.6),
                    width: 1.4,
                  ),
                ),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: isUserCorrect
                        ? AppColors.successContainer
                        : AppColors.errorContainer,
                    child: Icon(
                      isUserCorrect ? Icons.check : Icons.close,
                      size: 16,
                      color:
                          isUserCorrect ? AppColors.success : AppColors.error,
                    ),
                  ),
                  title: Text(
                    'Soal ${idx + 1}: ${q.pertanyaan}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    isUserCorrect
                        ? 'Benar: ${chosenOption?.text ?? "-"}'
                        : 'Jawaban Anda: ${chosenOption?.text ?? "Tidak terjawab"}',
                    style: TextStyle(
                      fontSize: 11,
                      color:
                          isUserCorrect ? AppColors.success : AppColors.error,
                    ),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Divider(),
                          Text(
                            'Jawaban Benar: ${rightOption?.text ?? "-"}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.success,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            q.penjelasan,
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
        ),
      ),
    );
  }
}
