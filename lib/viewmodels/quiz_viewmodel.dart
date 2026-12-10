import 'dart:async';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/services/firebase_suite_service.dart';
import 'package:seaward/data/models/quiz_model.dart';
import 'package:seaward/data/repositories/points_admin_repository.dart';
import 'package:seaward/data/repositories/quiz_repository.dart';
import 'package:seaward/viewmodels/points_admin_viewmodel.dart';

/// Aturan terpusat pembukaan kunci (unlock) antar-level kuis.
class QuizLevelUnlockResolver {
  QuizLevelUnlockResolver._();

  /// Level 1 selalu terbuka.
  /// Level N (untuk N >= 2) terbuka apabila Level (N - 1) telah berstatus selesai
  /// atau mencapai skor lulus minimum yang ditetapkan di [AppConstants].
  static bool isLevelUnlocked(
    int level,
    List<QuizLevelProgressModel> progressList,
  ) {
    if (level <= 1) return true;
    for (final progress in progressList) {
      if (progress.level == level - 1) {
        return progress.isCompleted ||
            AppConstants.isQuizScorePassing(
              progress.highestScore,
              AppConstants.quizQuestionsPerLevel,
            );
      }
    }
    return false;
  }
}

class QuizPlayState {
  final bool isLoading;
  final bool isSavingProgress;
  final QuizModel? currentQuiz;
  final List<QuizQuestionModel> questions;
  final int currentQuestionIndex;
  final String? selectedOptionId;
  final bool isAnswerSubmitted;
  final bool? isCurrentAnswerCorrect;
  final int score;
  final bool isQuizCompleted;
  final bool isLevelPassed;
  final bool isPerfectScore;
  final QuizBadgeModel? earnedBadge;
  final Map<String, String> userAnswersByQuestionId;
  final String? errorMessage;

  const QuizPlayState({
    this.isLoading = false,
    this.isSavingProgress = false,
    this.currentQuiz,
    this.questions = const [],
    this.currentQuestionIndex = 0,
    this.selectedOptionId,
    this.isAnswerSubmitted = false,
    this.isCurrentAnswerCorrect,
    this.score = 0,
    this.isQuizCompleted = false,
    this.isLevelPassed = false,
    this.isPerfectScore = false,
    this.earnedBadge,
    this.userAnswersByQuestionId = const {},
    this.errorMessage,
  });

  QuizQuestionModel? get currentQuestion =>
      questions.isNotEmpty &&
              currentQuestionIndex >= 0 &&
              currentQuestionIndex < questions.length
          ? questions[currentQuestionIndex]
          : null;

  QuizPlayState copyWith({
    bool? isLoading,
    bool? isSavingProgress,
    QuizModel? currentQuiz,
    List<QuizQuestionModel>? questions,
    int? currentQuestionIndex,
    String? selectedOptionId,
    bool clearSelectedOption = false,
    bool? isAnswerSubmitted,
    bool? isCurrentAnswerCorrect,
    bool clearCurrentEvaluation = false,
    int? score,
    bool? isQuizCompleted,
    bool? isLevelPassed,
    bool? isPerfectScore,
    QuizBadgeModel? earnedBadge,
    bool clearEarnedBadge = false,
    Map<String, String>? userAnswersByQuestionId,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return QuizPlayState(
      isLoading: isLoading ?? this.isLoading,
      isSavingProgress: isSavingProgress ?? this.isSavingProgress,
      currentQuiz: currentQuiz ?? this.currentQuiz,
      questions: questions ?? this.questions,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      selectedOptionId: clearSelectedOption
          ? null
          : (selectedOptionId ?? this.selectedOptionId),
      isAnswerSubmitted: isAnswerSubmitted ?? this.isAnswerSubmitted,
      isCurrentAnswerCorrect: clearCurrentEvaluation
          ? null
          : (isCurrentAnswerCorrect ?? this.isCurrentAnswerCorrect),
      score: score ?? this.score,
      isQuizCompleted: isQuizCompleted ?? this.isQuizCompleted,
      isLevelPassed: isLevelPassed ?? this.isLevelPassed,
      isPerfectScore: isPerfectScore ?? this.isPerfectScore,
      earnedBadge: clearEarnedBadge ? null : (earnedBadge ?? this.earnedBadge),
      userAnswersByQuestionId:
          userAnswersByQuestionId ?? this.userAnswersByQuestionId,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class QuizPlayViewModel extends StateNotifier<QuizPlayState> {
  final IQuizRepository _quizRepository;
  final PointsAdminRepository? _pointsRepository;
  final void Function(String userId)? _onProgressUpdated;
  final void Function()? _onPointsUpdated;
  int _sessionToken = 0;

  QuizPlayViewModel(
    this._quizRepository, [
    this._pointsRepository,
    this._onProgressUpdated,
    this._onPointsUpdated,
  ]) : super(const QuizPlayState());

  /// Fungsi penilaian terpusat: membandingkan ID opsi terpilih terhadap ID opsi benar.
  /// Tidak bergantung pada index tampilan sehingga tetap akurat meskipun soal dan opsi diacak.
  static bool evaluateChoice(
    QuizQuestionModel question,
    String? selectedOptionId,
  ) {
    return question.isOptionCorrect(selectedOptionId);
  }

  Future<void> startQuiz(
    QuizModel quiz, {
    bool shuffle = false,
    bool shuffleOptions = true,
    Random? random,
  }) async {
    final token = ++_sessionToken;

    state = QuizPlayState(
      isLoading: true,
      currentQuiz: quiz,
    );

    try {
      List<QuizQuestionModel> loadedQuestions =
          await _quizRepository.getQuestions(quiz.id);
      if (loadedQuestions.isEmpty && quiz.soal.isNotEmpty) {
        loadedQuestions = QuizRepository.validateQuestions(
          quiz.soal,
          sourceLabel: 'QuizModel/${quiz.id}',
          throwOnInvalid: true,
        );
      }

      if (loadedQuestions.isEmpty) {
        throw Exception('Daftar soal untuk ${quiz.judul} kosong atau tidak valid.');
      }

      List<QuizQuestionModel> preparedQuestions =
          List<QuizQuestionModel>.from(loadedQuestions);
      if (shuffle) {
        preparedQuestions.shuffle(random);
      }
      if (shuffleOptions) {
        preparedQuestions = preparedQuestions
            .map((q) => q.withShuffledOptions(random))
            .toList();
      }

      if (!mounted || token != _sessionToken) return;

      state = state.copyWith(
        isLoading: false,
        questions: preparedQuestions,
        currentQuestionIndex: 0,
        clearSelectedOption: true,
        isAnswerSubmitted: false,
        clearCurrentEvaluation: true,
        score: 0,
        isQuizCompleted: false,
        isLevelPassed: false,
        isPerfectScore: false,
        clearEarnedBadge: true,
        userAnswersByQuestionId: const {},
        clearErrorMessage: true,
      );
    } catch (e) {
      if (!mounted || token != _sessionToken) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> startQuizById(
    String quizId, {
    QuizModel? initialQuiz,
    bool shuffle = false,
    bool shuffleOptions = true,
    Random? random,
  }) async {
    if (initialQuiz != null) {
      await startQuiz(
        initialQuiz,
        shuffle: shuffle,
        shuffleOptions: shuffleOptions,
        random: random,
      );
      return;
    }

    final token = ++_sessionToken;
    state = const QuizPlayState(isLoading: true);

    try {
      final levels = await _quizRepository.getLevels();
      final match = levels.where((l) => l.id == quizId.trim());
      if (match.isEmpty) {
        throw Exception('Level kuis "$quizId" tidak ditemukan.');
      }
      if (!mounted || token != _sessionToken) return;
      await startQuiz(
        match.first,
        shuffle: shuffle,
        shuffleOptions: shuffleOptions,
        random: random,
      );
    } catch (e) {
      if (!mounted || token != _sessionToken) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Memilih tepat satu ID opsi (single-select). Diabaikan jika jawaban sudah dikunci.
  void selectOption(String optionId) {
    if (state.isAnswerSubmitted || state.isSavingProgress) return;
    final currentQuestion = state.currentQuestion;
    if (currentQuestion == null) return;

    final normalizedId = optionId.trim();
    if (currentQuestion.findOptionById(normalizedId) == null) return;

    state = state.copyWith(selectedOptionId: normalizedId);
  }

  /// Mengunci jawaban untuk soal aktif dan menghitung penilaian di satu tempat.
  void submitAnswer() {
    if (state.isAnswerSubmitted || state.isSavingProgress) return;
    final selectedId = state.selectedOptionId;
    if (selectedId == null || selectedId.trim().isEmpty) return;

    final question = state.currentQuestion;
    if (question == null) return;

    // Pastikan soal yang dinilai belum pernah dinilai sebelumnya dalam sesi ini
    if (state.userAnswersByQuestionId.containsKey(question.id)) return;

    final isCorrect = evaluateChoice(question, selectedId);
    final updatedScore = isCorrect ? state.score + 1 : state.score;

    final updatedAnswers =
        Map<String, String>.from(state.userAnswersByQuestionId);
    updatedAnswers[question.id] = selectedId.trim();

    state = state.copyWith(
      isAnswerSubmitted: true,
      isCurrentAnswerCorrect: isCorrect,
      score: updatedScore,
      userAnswersByQuestionId: updatedAnswers,
    );
  }

  /// Berpindah ke soal berikutnya atau menyelesaikan kuis setelah progres dipastikan tersimpan.
  Future<void> nextQuestion(String? userId) async {
    if (!state.isAnswerSubmitted ||
        state.isSavingProgress ||
        state.isQuizCompleted) {
      return;
    }

    if (state.currentQuestionIndex + 1 < state.questions.length) {
      state = state.copyWith(
        currentQuestionIndex: state.currentQuestionIndex + 1,
        clearSelectedOption: true,
        isAnswerSubmitted: false,
        clearCurrentEvaluation: true,
      );
      return;
    }

    // Soal terakhir selesai -> simpan progres ke SQLite/Repository TERLEBIH DAHULU
    // sebelum menampilkan layar selesai agar state tidak pernah hilang saat navigasi kembali.
    final activeQuiz = state.currentQuiz;
    final total = state.questions.length;
    final finalScore = state.score;
    final isPassed = AppConstants.isQuizScorePassing(finalScore, total);
    final isPerfect = finalScore == total && total > 0;
    final effectiveUserId =
        (userId != null && userId.trim().isNotEmpty)
            ? userId.trim()
            : 'local_guest_user';

    state = state.copyWith(
      isSavingProgress: true,
      clearErrorMessage: true,
    );

    QuizBadgeModel? earnedBadge;

    try {
      if (activeQuiz != null) {
        final level = activeQuiz.level;
        final existingList =
            await _quizRepository.getLocalLevelProgress(effectiveUserId);
        final matches = existingList.where((p) => p.level == level);
        final prevHighest =
            matches.isNotEmpty ? matches.first.highestScore : 0;
        final prevCompleted =
            matches.isNotEmpty ? matches.first.isCompleted : false;
        final prevCompletedAt =
            matches.isNotEmpty ? matches.first.completedAt : null;

        final newHighest =
            finalScore > prevHighest ? finalScore : prevHighest;
        final nowCompleted = prevCompleted || isPassed;

        final progress = QuizLevelProgressModel(
          userId: effectiveUserId,
          level: level,
          highestScore: newHighest,
          isCompleted: nowCompleted,
          completedAt: nowCompleted ? (prevCompletedAt ?? DateTime.now()) : null,
        );

        // WAJIB di-await hingga penyimpanan lokal selesai
        await _quizRepository.saveLevelProgress(progress);

        if (isPassed) {
          final badgeTitle =
              AppConstants.quizLevelBadges[level] ?? activeQuiz.badgeTitle;
          final badgeDesc =
              AppConstants.quizLevelDescriptions[level] ?? activeQuiz.deskripsi;
          earnedBadge = QuizBadgeModel(
            level: level,
            title: badgeTitle,
            description: badgeDesc,
            isUnlocked: true,
            unlockedAt: DateTime.now(),
          );
          await _quizRepository.saveBadge(effectiveUserId, earnedBadge);
        }

        // Beri tahu provider daftar level & lencana agar langsung me-refresh state
        _onProgressUpdated?.call(effectiveUserId);

        // Simpan riwayat skor & analitik secara aman (tidak memblokir pembukaan level jika offline)
        final result = QuizResultModel(
          id: const Uuid().v4(),
          idPengguna: effectiveUserId,
          idKuis: activeQuiz.id,
          judulKuis: activeQuiz.judul,
          skor: finalScore,
          totalSoal: total,
          waktuSelesai: DateTime.now(),
        );
        unawaited(_saveHistoryAndRewardsSafely(
          result: result,
          level: level,
          isPassed: isPassed,
          badgeTitle: earnedBadge?.title,
        ));
      }

      if (!mounted) return;
      state = state.copyWith(
        isSavingProgress: false,
        isQuizCompleted: true,
        isLevelPassed: isPassed,
        isPerfectScore: isPerfect,
        earnedBadge: earnedBadge,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isSavingProgress: false,
        errorMessage: 'Gagal menyimpan progres level: $e',
      );
    }
  }

  Future<void> _saveHistoryAndRewardsSafely({
    required QuizResultModel result,
    required int level,
    required bool isPassed,
    String? badgeTitle,
  }) async {
    try {
      await FirebaseSuiteService.instance.logCompleteQuiz(
        level: level,
        score: result.skor,
        passed: isPassed,
      );
    } catch (_) {}

    try {
      await _quizRepository.saveResult(result);
    } catch (_) {}

    if (isPassed && badgeTitle != null) {
      try {
        await _pointsRepository?.claimActivityPoints(
          type: 'quiz_reward',
          amount: 20,
          reason: 'Menyelesaikan Kuis Level $level ($badgeTitle)',
          referenceId: 'quiz_lvl_$level',
        );
        _onPointsUpdated?.call();
      } catch (_) {}
    }
  }
}

/// Sumber tunggal identitas pengguna kuis agar pembacaan dan penyimpanan progres
/// tidak pernah berbeda key saat profil pengguna masih dimuat secara asinkron.
final activeQuizUserIdProvider = Provider<String>((ref) {
  final authUid = ref.watch(authStateStreamProvider).valueOrNull?.uid;
  if (authUid != null && authUid.trim().isNotEmpty) {
    return authUid.trim();
  }
  final profileId = ref.watch(currentUserProfileProvider).valueOrNull?.id;
  if (profileId != null && profileId.trim().isNotEmpty) {
    return profileId.trim();
  }
  return 'local_guest_user';
});

final quizPlayViewModelProvider =
    StateNotifierProvider.autoDispose<QuizPlayViewModel, QuizPlayState>((ref) {
  var isDisposed = false;
  ref.onDispose(() => isDisposed = true);

  return QuizPlayViewModel(
    ref.watch(quizRepositoryProvider),
    ref.watch(pointsAdminRepositoryProvider),
    (String updatedUserId) {
      if (isDisposed) return;
      ref.invalidate(userQuizProgressProvider(updatedUserId));
      ref.invalidate(userQuizBadgesProvider(updatedUserId));
    },
    () {
      if (isDisposed) return;
      ref.invalidate(currentUserProfileProvider);
      ref.invalidate(userPointSummaryProvider);
      ref.invalidate(adminStatsProvider);
    },
  );
});

final quizLevelsProvider = FutureProvider<List<QuizModel>>((ref) async {
  final repo = ref.watch(quizRepositoryProvider);
  return await repo.getLevels();
});

final userQuizProgressProvider =
    StreamProvider.family<List<QuizLevelProgressModel>, String>((ref, userId) {
  final repo = ref.watch(quizRepositoryProvider);
  return repo.getUserProgressStream(userId);
});

final userQuizBadgesProvider =
    StreamProvider.family<List<QuizBadgeModel>, String>((ref, userId) {
  final repo = ref.watch(quizRepositoryProvider);
  return repo.getUserBadgesStream(userId);
});

final userQuizHistoryProvider =
    StreamProvider.family<List<QuizResultModel>, String>((ref, userId) {
  final repo = ref.watch(quizRepositoryProvider);
  return repo.getUserHistory(userId);
});
