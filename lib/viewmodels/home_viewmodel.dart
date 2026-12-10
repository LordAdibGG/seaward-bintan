import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/data/models/article_model.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/data/models/report_model.dart';
import 'package:seaward/data/repositories/article_repository.dart';
import 'package:seaward/data/repositories/biota_repository.dart';
import 'package:seaward/data/repositories/quiz_repository.dart';
import 'package:seaward/data/repositories/report_repository.dart';

class HomeState {
  final bool isLoading;
  final List<PublicReportModel> recentVerifiedReports;
  final List<BiotaModel> featuredBiota;
  final List<ArticleModel> recentArticles;
  final int todayReportCount;
  final String? errorMessage;

  const HomeState({
    this.isLoading = false,
    this.recentVerifiedReports = const [],
    this.featuredBiota = const [],
    this.recentArticles = const [],
    this.todayReportCount = 0,
    this.errorMessage,
  });

  HomeState copyWith({
    bool? isLoading,
    List<PublicReportModel>? recentVerifiedReports,
    List<BiotaModel>? featuredBiota,
    List<ArticleModel>? recentArticles,
    int? todayReportCount,
    String? errorMessage,
  }) {
    return HomeState(
      isLoading: isLoading ?? this.isLoading,
      recentVerifiedReports: recentVerifiedReports ?? this.recentVerifiedReports,
      featuredBiota: featuredBiota ?? this.featuredBiota,
      recentArticles: recentArticles ?? this.recentArticles,
      todayReportCount: todayReportCount ?? this.todayReportCount,
      errorMessage: errorMessage,
    );
  }
}

class HomeViewModel extends StateNotifier<HomeState> {
  final IReportRepository _reportRepository;
  final IBiotaRepository _biotaRepository;
  final IArticleRepository _articleRepository;
  final IQuizRepository _quizRepository;

  HomeViewModel({
    required IReportRepository reportRepository,
    required IBiotaRepository biotaRepository,
    required IArticleRepository articleRepository,
    required IQuizRepository quizRepository,
    String? initialUserId,
  })  : _reportRepository = reportRepository,
        _biotaRepository = biotaRepository,
        _articleRepository = articleRepository,
        _quizRepository = quizRepository,
        super(const HomeState()) {
    loadHomeData(initialUserId);
  }

  Future<void> loadHomeData([String? userId]) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      // 1. Initial seeds if needed
      await _biotaRepository.seedInitialDataIfEmpty();
      await _articleRepository.seedInitialArticlesIfEmpty();
      await _quizRepository.seedInitialQuizzesIfEmpty();

      // 2. Load featured biota from cache
      final biota = await _biotaRepository.getBiotaList();
      final featured = biota.take(5).toList();

      // 3. User quota
      int todayQuota = 0;
      if (userId != null && userId.isNotEmpty) {
        try {
          todayQuota = await _reportRepository.getTodayDailyQuota(userId);
        } catch (_) {}
      }

      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        featuredBiota: featured,
        todayReportCount: todayQuota,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }
}

final homeViewModelProvider = StateNotifierProvider<HomeViewModel, HomeState>((ref) {
  final currentUid = ref.watch(authStateStreamProvider).valueOrNull?.uid;
  return HomeViewModel(
    reportRepository: ref.watch(reportRepositoryProvider),
    biotaRepository: ref.watch(biotaRepositoryProvider),
    articleRepository: ref.watch(articleRepositoryProvider),
    quizRepository: ref.watch(quizRepositoryProvider),
    initialUserId: currentUid,
  );
});

final publicReportsStreamProvider = StreamProvider<List<PublicReportModel>>((ref) {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.getPublicReportsStream();
});

final articlesStreamProvider = StreamProvider.family<List<ArticleModel>, String?>((ref, category) {
  final repo = ref.watch(articleRepositoryProvider);
  return repo.getArticles(category: category);
});
