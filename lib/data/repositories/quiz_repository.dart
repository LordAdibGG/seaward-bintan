import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/core/services/local_database_service.dart';
import 'package:seaward/data/models/quiz_model.dart';
import 'package:seaward/data/services/firestore_service.dart';

abstract class IQuizRepository {
  Stream<List<QuizModel>> getQuizzes();
  Future<List<QuizModel>> getLevels();
  Future<List<QuizQuestionModel>> getQuestions(String quizId);
  Future<void> seedInitialQuizzesIfEmpty({bool force = false});
  Future<void> saveResult(QuizResultModel result);
  Stream<List<QuizResultModel>> getUserHistory(String userId);

  // Level & Badge Achievements
  Future<void> saveLevelProgress(QuizLevelProgressModel progress);
  Future<List<QuizLevelProgressModel>> getLocalLevelProgress(String userId);
  Stream<List<QuizLevelProgressModel>> getUserProgressStream(String userId);
  Future<void> saveBadge(String userId, QuizBadgeModel badge);
  Future<List<QuizBadgeModel>> getLocalBadges(String userId);
  Stream<List<QuizBadgeModel>> getUserBadgesStream(String userId);
  Future<bool> isLevelUnlocked(String userId, int level);
}

class QuizRepository implements IQuizRepository {
  final IFirestoreService? _firestoreService;
  final LocalDatabaseService _localDb;
  final Future<String> Function()? _seedJsonLoader;

  // Broadcast notifier lokal agar UI langsung bereaksi saat progres/lencana disimpan
  // ke SQLite tanpa harus menunggu siklus jaringan Firestore atau restart aplikasi.
  final Map<String, StreamController<List<QuizLevelProgressModel>>>
      _progressControllers = {};
  final Map<String, StreamController<List<QuizBadgeModel>>> _badgeControllers =
      {};

  QuizRepository({
    IFirestoreService? firestoreService,
    LocalDatabaseService? localDb,
    Future<String> Function()? seedJsonLoader,
    bool enableFirestore = true,
  })  : _firestoreService =
            enableFirestore ? (firestoreService ?? FirestoreService()) : firestoreService,
        _localDb = localDb ?? LocalDatabaseService.instance,
        _seedJsonLoader = seedJsonLoader;

  StreamController<List<QuizLevelProgressModel>> _progressControllerFor(
    String userId,
  ) {
    final key = userId.trim();
    return _progressControllers.putIfAbsent(
      key,
      () => StreamController<List<QuizLevelProgressModel>>.broadcast(),
    );
  }

  StreamController<List<QuizBadgeModel>> _badgeControllerFor(String userId) {
    final key = userId.trim();
    return _badgeControllers.putIfAbsent(
      key,
      () => StreamController<List<QuizBadgeModel>>.broadcast(),
    );
  }

  /// Validasi terpusat setiap daftar soal sebelum dipakai aplikasi.
  /// Jika ditemukan soal dengan 0 atau >1 jawaban benar, opsi < 3, atau opsi duplikat,
  /// error dicatat dengan jelas dan soal rusak tersebut ditolak.
  static List<QuizQuestionModel> validateQuestions(
    List<QuizQuestionModel> rawQuestions, {
    required String sourceLabel,
    bool throwOnInvalid = false,
  }) {
    final validQuestions = <QuizQuestionModel>[];
    final seenQuestionIds = <String>{};

    for (final question in rawQuestions) {
      final validation = question.validate();
      if (!validation.isValid) {
        final message =
            '[QuizRepository][VALIDASI SOAL GAGAL][$sourceLabel] ${validation.errorMessage}';
        debugPrint(message);
        if (throwOnInvalid) {
          throw ValidationException(
            validation.errorMessage ?? 'Data soal kuis tidak valid.',
            code: 'invalid-quiz-question',
          );
        }
        continue;
      }

      if (!seenQuestionIds.add(question.id.trim())) {
        final dupMsg =
            '[QuizRepository][VALIDASI SOAL GAGAL][$sourceLabel] ID soal duplikat "${question.id}".';
        debugPrint(dupMsg);
        if (throwOnInvalid) {
          throw ValidationException(
            'Ditemukan ID soal duplikat "${question.id}".',
            code: 'duplicate-quiz-question',
          );
        }
        continue;
      }

      validQuestions.add(question);
    }

    return validQuestions;
  }

  Future<List<QuizModel>> _loadValidatedSeedLevels() async {
    final loader = _seedJsonLoader ??
        () => rootBundle.loadString('assets/data/seed_quizzes.json');
    final jsonStr = await loader();
    final List<dynamic> list = jsonDecode(jsonStr) as List<dynamic>;

    final parsedLevels = <QuizModel>[];
    for (final item in list) {
      if (item is! Map) continue;
      final quiz = QuizModel.fromJson(Map<String, dynamic>.from(item));
      final validSoal = validateQuestions(
        quiz.soal,
        sourceLabel: 'seed_quizzes.json/${quiz.id}',
        throwOnInvalid: true,
      );
      parsedLevels.add(quiz.copyWith(soal: validSoal));
    }

    parsedLevels.sort((a, b) => a.level.compareTo(b.level));
    return parsedLevels;
  }

  @override
  Stream<List<QuizModel>> getQuizzes() {
    final fs = _firestoreService;
    if (fs == null) return const Stream.empty();
    return fs.getQuizzesStream();
  }

  @override
  Future<void> seedInitialQuizzesIfEmpty({bool force = false}) async {
    final fs = _firestoreService;
    if (fs == null) return;

    try {
      final localQuizzes = await _loadValidatedSeedLevels();

      if (!force) {
        final existingFs = await fs.getAllQuizzesFromFirestore();
        if (existingFs.length >= AppConstants.quizTotalLevels) {
          // Pastikan dokumen soal di Firestore juga sudah valid (memiliki tepat 1 jawaban benar)
          final sampleQuestions =
              await fs.getQuizQuestions(localQuizzes.first.id);
          final validatedSample = validateQuestions(
            sampleQuestions,
            sourceLabel: 'firestore_check/${localQuizzes.first.id}',
          );
          if (sampleQuestions.isNotEmpty &&
              validatedSample.length == sampleQuestions.length) {
            return;
          }
        }
      }

      await fs.seedQuizzesBatch(localQuizzes);
    } catch (e) {
      debugPrint('[QuizRepository] Info sinkronisasi seed kuis: $e');
    }
  }

  @override
  Future<List<QuizModel>> getLevels() async {
    final levels = await _loadValidatedSeedLevels();

    // Sinkronkan ke Firestore secara non-blocking di latar belakang
    unawaited(seedInitialQuizzesIfEmpty());

    return levels;
  }

  @override
  Future<List<QuizQuestionModel>> getQuestions(String quizId) async {
    final normalizedId = quizId.trim();
    if (normalizedId.isEmpty) {
      throw const ValidationException(
        'ID kuis tidak boleh kosong.',
        code: 'empty-quiz-id',
      );
    }

    // 1. Utamakan data seed teraudit yang sudah tervalidasi ketat
    try {
      final levels = await _loadValidatedSeedLevels();
      final match = levels.where((l) => l.id == normalizedId);
      if (match.isNotEmpty && match.first.soal.isNotEmpty) {
        return match.first.soal;
      }
    } on ValidationException {
      rethrow;
    } catch (e) {
      debugPrint('[QuizRepository] Gagal membaca seed lokal untuk $normalizedId: $e');
    }

    // 2. Fallback ke Firestore dengan validasi ketat
    final fs = _firestoreService;
    if (fs != null) {
      try {
        final fsQuestions = await fs.getQuizQuestions(normalizedId);
        final validFsQuestions = validateQuestions(
          fsQuestions,
          sourceLabel: 'Firestore/$normalizedId',
        );
        if (validFsQuestions.isNotEmpty) {
          return validFsQuestions;
        }
      } catch (e) {
        debugPrint('[QuizRepository] Gagal mengambil soal Firestore $normalizedId: $e');
      }
    }

    throw ValidationException(
      'Soal yang valid untuk kuis "$normalizedId" tidak ditemukan.',
      code: 'quiz-questions-empty',
    );
  }

  @override
  Future<void> saveResult(QuizResultModel result) async {
    final fs = _firestoreService;
    if (fs == null) return;
    await fs
        .saveQuizResult(result)
        .timeout(const Duration(seconds: 4));
  }

  @override
  Stream<List<QuizResultModel>> getUserHistory(String userId) {
    final fs = _firestoreService;
    if (fs == null) return Stream.value(const []);
    return fs.getUserQuizHistoryStream(userId);
  }

  static List<QuizLevelProgressModel> mergeProgressLists(
    List<QuizLevelProgressModel> primary,
    List<QuizLevelProgressModel> secondary,
  ) {
    final byLevel = <int, QuizLevelProgressModel>{};
    for (final item in primary) {
      byLevel[item.level] = item;
    }
    for (final item in secondary) {
      final existing = byLevel[item.level];
      byLevel[item.level] =
          existing != null ? existing.mergeWith(item) : item;
    }
    final merged = byLevel.values.toList()
      ..sort((a, b) => a.level.compareTo(b.level));
    return merged;
  }

  @override
  Future<void> saveLevelProgress(QuizLevelProgressModel progress) async {
    final normalizedUserId = progress.userId.trim();
    if (normalizedUserId.isEmpty) return;

    // 1. Wajib simpan ke penyimpanan lokal terlebih dahulu dan di-await penuh
    await _localDb.saveQuizLevelProgress(progress);

    // 2. Emit pembaruan langsung ke stream progres lokal agar halaman Daftar Level seketika ter-update
    final updatedLocal =
        await _localDb.getQuizLevelProgressList(normalizedUserId);
    final controller = _progressControllerFor(normalizedUserId);
    if (!controller.isClosed) {
      controller.add(updatedLocal);
    }

    // 3. Sinkronkan ke Firestore dengan batas waktu aman agar kendala jaringan tidak menggagalkan proses lokal
    final fs = _firestoreService;
    if (fs != null) {
      final savedItem = updatedLocal.where((p) => p.level == progress.level);
      final toSync = savedItem.isNotEmpty ? savedItem.first : progress;
      try {
        await fs
            .saveLevelProgress(toSync)
            .timeout(const Duration(seconds: 4));
      } catch (e) {
        debugPrint('[QuizRepository] Sinkronisasi progres cloud tertunda (tersimpan aman di lokal): $e');
      }
    }
  }

  @override
  Future<List<QuizLevelProgressModel>> getLocalLevelProgress(
    String userId,
  ) async {
    return await _localDb.getQuizLevelProgressList(userId.trim());
  }

  @override
  Stream<List<QuizLevelProgressModel>> getUserProgressStream(String userId) {
    final normalizedUserId = userId.trim();
    if (normalizedUserId.isEmpty) {
      return Stream.value(const []);
    }

    late final StreamController<List<QuizLevelProgressModel>> outController;
    StreamSubscription<List<QuizLevelProgressModel>>? localSub;
    StreamSubscription<List<QuizLevelProgressModel>>? remoteSub;

    outController = StreamController<List<QuizLevelProgressModel>>(
      onListen: () async {
        List<QuizLevelProgressModel> currentLocal = const [];
        try {
          currentLocal =
              await _localDb.getQuizLevelProgressList(normalizedUserId);
        } catch (e) {
          debugPrint('[QuizRepository] Gagal membaca progres lokal awal: $e');
        }
        if (!outController.isClosed) {
          outController.add(currentLocal);
        }

        // Dengarkan perubahan lokal seketika dari saveLevelProgress
        localSub = _progressControllerFor(normalizedUserId).stream.listen(
          (updatedLocal) {
            if (!outController.isClosed) {
              outController.add(updatedLocal);
            }
          },
        );

        // Dengarkan pembaruan dari Cloud Firestore (jika tersedia) dan gabungkan secara monotonik
        final fs = _firestoreService;
        if (fs != null) {
          remoteSub = fs.getUserLevelProgressStream(normalizedUserId).listen(
            (remoteList) async {
              try {
                final latestLocal =
                    await _localDb.getQuizLevelProgressList(normalizedUserId);
                final merged = mergeProgressLists(latestLocal, remoteList);
                final remoteMap = {for (final r in remoteList) r.level: r};
                for (final item in merged) {
                  await _localDb.saveQuizLevelProgress(item);
                  // Outbound sync: jika progres lokal lebih maju dari cloud (selesai saat offline), unggah ke Firestore
                  final remoteItem = remoteMap[item.level];
                  final localIsAhead = remoteItem == null ||
                      item.highestScore > remoteItem.highestScore ||
                      (item.isCompleted && !remoteItem.isCompleted);
                  if (localIsAhead && normalizedUserId != 'local_guest_user') {
                    try {
                      await fs
                          .saveLevelProgress(item)
                          .timeout(const Duration(seconds: 4));
                    } catch (_) {}
                  }
                }
                if (!outController.isClosed) {
                  outController.add(merged);
                }
              } catch (e) {
                debugPrint('[QuizRepository] Gagal menggabungkan progres cloud: $e');
              }
            },
            onError: (Object err) {
              // Jangan hentikan stream jika offline atau aturan Firestore menolak tamu
              debugPrint('[QuizRepository] Stream progres cloud offline/terbatas: $err');
            },
          );
        }
      },
      onCancel: () async {
        await localSub?.cancel();
        await remoteSub?.cancel();
      },
    );

    return outController.stream;
  }

  @override
  Future<void> saveBadge(String userId, QuizBadgeModel badge) async {
    final normalizedUserId = userId.trim();
    if (normalizedUserId.isEmpty) return;

    await _localDb.saveQuizBadge(normalizedUserId, badge);
    final updatedBadges = await _localDb.getUserQuizBadges(normalizedUserId);
    final controller = _badgeControllerFor(normalizedUserId);
    if (!controller.isClosed) {
      controller.add(updatedBadges);
    }

    final fs = _firestoreService;
    if (fs != null) {
      try {
        await fs
            .saveQuizBadge(normalizedUserId, badge)
            .timeout(const Duration(seconds: 4));
      } catch (e) {
        debugPrint('[QuizRepository] Sinkronisasi lencana cloud tertunda: $e');
      }
    }
  }

  @override
  Future<List<QuizBadgeModel>> getLocalBadges(String userId) async {
    return await _localDb.getUserQuizBadges(userId.trim());
  }

  @override
  Stream<List<QuizBadgeModel>> getUserBadgesStream(String userId) {
    final normalizedUserId = userId.trim();
    if (normalizedUserId.isEmpty) {
      return Stream.value(const []);
    }

    late final StreamController<List<QuizBadgeModel>> outController;
    StreamSubscription<List<QuizBadgeModel>>? localSub;
    StreamSubscription<List<QuizBadgeModel>>? remoteSub;

    outController = StreamController<List<QuizBadgeModel>>(
      onListen: () async {
        List<QuizBadgeModel> initialBadges = const [];
        try {
          initialBadges = await _localDb.getUserQuizBadges(normalizedUserId);
        } catch (e) {
          debugPrint('[QuizRepository] Gagal membaca lencana lokal awal: $e');
        }
        if (!outController.isClosed) {
          outController.add(initialBadges);
        }

        localSub = _badgeControllerFor(normalizedUserId).stream.listen(
          (updated) {
            if (!outController.isClosed) {
              outController.add(updated);
            }
          },
        );

        final fs = _firestoreService;
        if (fs != null) {
          remoteSub = fs.getUserBadgesStream(normalizedUserId).listen(
            (remoteBadges) async {
              try {
                for (final b in remoteBadges) {
                  await _localDb.saveQuizBadge(normalizedUserId, b);
                }
                final merged =
                    await _localDb.getUserQuizBadges(normalizedUserId);
                if (!outController.isClosed) {
                  outController.add(
                    merged.isNotEmpty ? merged : remoteBadges,
                  );
                }
              } catch (_) {}
            },
            onError: (Object err) {
              debugPrint('[QuizRepository] Stream lencana cloud offline/terbatas: $err');
            },
          );
        }
      },
      onCancel: () async {
        await localSub?.cancel();
        await remoteSub?.cancel();
      },
    );

    return outController.stream;
  }

  @override
  Future<bool> isLevelUnlocked(String userId, int level) async {
    if (level <= 1) return true;
    final progressList = await _localDb.getQuizLevelProgressList(userId.trim());
    final prevMatches = progressList.where((p) => p.level == level - 1);
    if (prevMatches.isEmpty) return false;
    return prevMatches.first.isCompleted;
  }

  void dispose() {
    for (final ctrl in _progressControllers.values) {
      if (!ctrl.isClosed) ctrl.close();
    }
    _progressControllers.clear();
    for (final ctrl in _badgeControllers.values) {
      if (!ctrl.isClosed) ctrl.close();
    }
    _badgeControllers.clear();
  }
}
