import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/core/services/local_database_service.dart';
import 'package:seaward/data/models/quiz_model.dart';
import 'package:seaward/data/repositories/quiz_repository.dart';
import 'package:seaward/viewmodels/quiz_viewmodel.dart';

void main() {
  group('10-Level Quiz System, Grading & Level Unlock Verification', () {
    late String rawSeedJson;
    late List<QuizModel> levels;

    setUpAll(() {
      final file = File('assets/data/seed_quizzes.json');
      rawSeedJson = file.readAsStringSync();
      final List<dynamic> list = jsonDecode(rawSeedJson) as List<dynamic>;
      levels = list
          .map((item) => QuizModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    });

    test('Contains exactly 10 levels numbered 1 to 10 with 100 unique questions', () {
      expect(levels.length, equals(10));
      int totalQuestions = 0;
      final questionTexts = <String>{};
      final questionIds = <String>{};

      for (int i = 0; i < 10; i++) {
        final lvl = levels[i];
        expect(lvl.level, equals(i + 1));
        expect(lvl.soal.length, equals(10));
        totalQuestions += lvl.soal.length;

        for (final q in lvl.soal) {
          expect(questionTexts.add(q.pertanyaan), isTrue,
              reason: 'Duplicate question text: ${q.pertanyaan}');
          expect(questionIds.add(q.id), isTrue,
              reason: 'Duplicate question ID: ${q.id}');
        }
      }
      expect(totalQuestions, equals(100));
    });

    test('BUG 1: Every seed question has 4 unique options and strictly 1 correct answer', () {
      final optionIdDistribution = <String, int>{};

      for (final lvl in levels) {
        final validated = QuizRepository.validateQuestions(
          lvl.soal,
          sourceLabel: lvl.id,
          throwOnInvalid: true,
        );
        expect(validated.length, equals(10));

        for (final q in validated) {
          final check = q.validate();
          expect(check.isValid, isTrue, reason: check.errorMessage);
          expect(q.opsi.length, equals(4));
          expect(q.opsi.where((o) => o.isCorrect).length, equals(1));
          expect(q.correctOptionId, isNotNull);
          expect(q.penjelasan.trim().isNotEmpty, isTrue);

          final rightId = q.correctOptionId!;
          optionIdDistribution[rightId] = (optionIdDistribution[rightId] ?? 0) + 1;
        }
      }

      // Pastikan kunci jawaban tersebar merata (tidak menumpuk di opsi A)
      expect(optionIdDistribution['opt_a'], equals(25));
      expect(optionIdDistribution['opt_b'], equals(25));
      expect(optionIdDistribution['opt_c'], equals(25));
      expect(optionIdDistribution['opt_d'], equals(25));
    });

    test('BUG 1: Model safely parses int/bool/String flags and rejects missing/multi-correct questions', () {
      final parsedFromMixedTypes = QuizQuestionModel.fromMap({
        'id': 'q_mixed',
        'id_kuis': 'quiz_lvl_01',
        'pertanyaan': 'Contoh soal parsing tipe campuran?',
        'opsi': [
          {'id': 'a', 'teks': 'Opsi Satu', 'apakah_benar': 0},
          {'id': 'b', 'teks': 'Opsi Dua', 'apakah_benar': '1'},
          {'id': 'c', 'teks': 'Opsi Tiga', 'apakah_benar': 'false'},
          {'id': 'd', 'teks': 'Opsi Empat', 'apakah_benar': false},
        ],
        'penjelasan': 'Penjelasan singkat.',
      });

      expect(parsedFromMixedTypes.validate().isValid, isTrue);
      expect(parsedFromMixedTypes.correctOptionId, equals('b'));

      // Soal dengan >1 jawaban benar wajib ditolak oleh validasi repository
      final multiCorrect = QuizQuestionModel.fromMap({
        'id': 'q_multi_true',
        'id_kuis': 'quiz_lvl_01',
        'pertanyaan': 'Soal rusak dengan dua jawaban benar?',
        'opsi': [
          {'id': 'a', 'teks': 'Benar 1', 'apakah_benar': true},
          {'id': 'b', 'teks': 'Benar 2', 'apakah_benar': 'true'},
          {'id': 'c', 'teks': 'Salah 3', 'apakah_benar': false},
        ],
        'penjelasan': 'Rusak.',
      });
      expect(multiCorrect.validate().isValid, isFalse);
      expect(
        () => QuizRepository.validateQuestions(
          [multiCorrect],
          sourceLabel: 'test',
          throwOnInvalid: true,
        ),
        throwsA(isA<ValidationException>()),
      );

      // Soal legacy tanpa field jawaban_benar TIDAK boleh otomatis menganggap index 0 benar
      final missingKeyLegacy = QuizQuestionModel.fromMap({
        'id': 'q_missing_key',
        'id_kuis': 'quiz_lvl_01',
        'pertanyaan': 'Soal tanpa kunci?',
        'pilihan': ['A', 'B', 'C', 'D'],
        'penjelasan': 'Rusak.',
      });
      expect(missingKeyLegacy.validate().isValid, isFalse);
      expect(missingKeyLegacy.correctOptionId, isNull);
    });

    test('BUG 2: Answer evaluation returns true for right option and false for wrong option, with and without shuffle', () async {
      final sampleQuestion = levels.first.soal.first;
      final rightOptionId = sampleQuestion.correctOptionId!;
      final wrongOptionId =
          sampleQuestion.opsi.firstWhere((o) => !o.isCorrect).id;

      // 1. Tanpa shuffle
      expect(
        QuizPlayViewModel.evaluateChoice(sampleQuestion, rightOptionId),
        isTrue,
      );
      expect(
        QuizPlayViewModel.evaluateChoice(sampleQuestion, '  $rightOptionId  '),
        isTrue,
      );
      expect(
        QuizPlayViewModel.evaluateChoice(sampleQuestion, wrongOptionId),
        isFalse,
      );
      expect(QuizPlayViewModel.evaluateChoice(sampleQuestion, null), isFalse);

      // 2. Dengan shuffle berulang kali menggunakan berbagai seed Random
      for (int seed = 1; seed <= 20; seed++) {
        final shuffledQuestion =
            sampleQuestion.withShuffledOptions(Random(seed));
        expect(
          QuizPlayViewModel.evaluateChoice(shuffledQuestion, rightOptionId),
          isTrue,
          reason: 'Right option ID must stay true after shuffle (seed $seed)',
        );
        expect(
          QuizPlayViewModel.evaluateChoice(shuffledQuestion, wrongOptionId),
          isFalse,
          reason: 'Wrong option ID must stay false after shuffle (seed $seed)',
        );
      }

      // 3. Verifikasi alur ViewModel (reset pilihan antar-soal & anti double-submit)
      final localDb = LocalDatabaseService.forTesting();
      final repo = QuizRepository(
        localDb: localDb,
        seedJsonLoader: () async => rawSeedJson,
        enableFirestore: false,
      );
      final vm = QuizPlayViewModel(repo);
      await vm.startQuiz(
        levels.first,
        shuffle: true,
        shuffleOptions: true,
        random: Random(42),
      );

      final q1 = vm.state.currentQuestion!;
      final q1Right = q1.correctOptionId!;
      vm.selectOption(q1Right);
      vm.submitAnswer();
      // Panggilan submitAnswer kedua tidak boleh menambah skor dua kali
      vm.submitAnswer();
      expect(vm.state.score, equals(1));
      expect(vm.state.isCurrentAnswerCorrect, isTrue);

      await vm.nextQuestion('tester_u1');
      expect(vm.state.currentQuestionIndex, equals(1));
      expect(vm.state.selectedOptionId, isNull);
      expect(vm.state.isAnswerSubmitted, isFalse);

      // Pilih jawaban salah pada soal ke-2
      final q2 = vm.state.currentQuestion!;
      final q2Wrong = q2.opsi.firstWhere((o) => !o.isCorrect).id;
      vm.selectOption(q2Wrong);
      vm.submitAnswer();
      expect(vm.state.isCurrentAnswerCorrect, isFalse);
      expect(vm.state.score, equals(1));
    });

    test('BUG 3: Completing Level 1 unlocks Level 2 immediately and persists across app restart', () async {
      // Gunakan backing store bersama untuk mensimulasikan tutup & buka ulang aplikasi
      final persistedDiskSimulation = <String, QuizLevelProgressModel>{};
      final persistedBadgesSimulation = <String, QuizBadgeModel>{};
      const userId = 'mahasiswa_bintan_01';

      // --- SESI APLIKASI 1 ---
      final dbSession1 = LocalDatabaseService.forTesting(
        sharedProgressStore: persistedDiskSimulation,
        sharedBadgeStore: persistedBadgesSimulation,
      );
      final repoSession1 = QuizRepository(
        localDb: dbSession1,
        seedJsonLoader: () async => rawSeedJson,
        enableFirestore: false,
      );

      // Awalnya: Level 1 terbuka, Level 2 terkunci
      expect(await repoSession1.isLevelUnlocked(userId, 1), isTrue);
      expect(await repoSession1.isLevelUnlocked(userId, 2), isFalse);

      bool callbackTriggered = false;
      final vmSession1 = QuizPlayViewModel(
        repoSession1,
        null,
        (updatedUid) {
          if (updatedUid == userId) callbackTriggered = true;
        },
      );

      // Kerjakan Level 1 sampai tuntas dengan skor lulus (8/10 >= ambang minimum 7/10)
      await vmSession1.startQuiz(
        levels[0],
        shuffle: true,
        shuffleOptions: true,
        random: Random(99),
      );

      for (int i = 0; i < 10; i++) {
        final q = vmSession1.state.currentQuestion!;
        final chosenId = i < 8
            ? q.correctOptionId!
            : q.opsi.firstWhere((o) => !o.isCorrect).id;
        vmSession1.selectOption(chosenId);
        vmSession1.submitAnswer();
        await vmSession1.nextQuestion(userId);
      }

      expect(vmSession1.state.isQuizCompleted, isTrue);
      expect(vmSession1.state.isLevelPassed, isTrue);
      expect(vmSession1.state.score, equals(8));
      expect(callbackTriggered, isTrue);

      // Level 2 langsung terbuka pada sesi yang sama tanpa restart!
      final progressAfterFinish = await repoSession1.getLocalLevelProgress(userId);
      expect(
        QuizLevelUnlockResolver.isLevelUnlocked(2, progressAfterFinish),
        isTrue,
      );
      expect(await repoSession1.isLevelUnlocked(userId, 2), isTrue);
      expect(await repoSession1.isLevelUnlocked(userId, 3), isFalse);

      // --- SESI APLIKASI 2 (Simulasi Tutup & Buka Ulang Aplikasi) ---
      vmSession1.dispose();
      final dbSession2 = LocalDatabaseService.forTesting(
        sharedProgressStore: persistedDiskSimulation,
        sharedBadgeStore: persistedBadgesSimulation,
      );
      final repoSession2 = QuizRepository(
        localDb: dbSession2,
        seedJsonLoader: () async => rawSeedJson,
        enableFirestore: false,
      );

      final reloadedStreamFirstEmission =
          await repoSession2.getUserProgressStream(userId).first;
      expect(
        QuizLevelUnlockResolver.isLevelUnlocked(2, reloadedStreamFirstEmission),
        isTrue,
      );
      expect(await repoSession2.isLevelUnlocked(userId, 2), isTrue);

      // Pastikan percobaan ulang dengan skor rendah (3/10) TIDAK mengunci kembali Level 2
      await repoSession2.saveLevelProgress(
        const QuizLevelProgressModel(
          userId: userId,
          level: 1,
          highestScore: 3,
          isCompleted: false,
        ),
      );
      expect(await repoSession2.isLevelUnlocked(userId, 2), isTrue);
    });

    test('Level badge titles match official SeaWard specification', () {
      expect(AppConstants.quizLevelBadges.length, equals(10));
      expect(AppConstants.quizLevelBadges[1], equals('Pemula Laut'));
      expect(AppConstants.quizLevelBadges[10], equals('Legenda Penjaga Laut'));
    });
  });
}
