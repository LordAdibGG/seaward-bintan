import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:seaward/core/constants/app_constants.dart';

/// Utilitas konversi tipe data defensif untuk mencegah salah baca tipe
/// antara SQLite (int 0/1), JSON/Firestore (bool), maupun String ("true"/"1").
class QuizValueParser {
  QuizValueParser._();

  static bool parseBool(dynamic raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw.toInt() == 1;
    if (raw is String) {
      final normalized = raw.trim().toLowerCase();
      return normalized == 'true' ||
          normalized == '1' ||
          normalized == 'ya' ||
          normalized == 'yes';
    }
    return false;
  }

  static int? tryParseInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }

  static int parseInt(dynamic raw, {int fallback = 0}) {
    return tryParseInt(raw) ?? fallback;
  }
}

/// Hasil pemeriksaan integritas satu butir soal kuis.
class QuizQuestionValidationResult {
  final bool isValid;
  final String? errorMessage;

  const QuizQuestionValidationResult.valid()
      : isValid = true,
        errorMessage = null;

  const QuizQuestionValidationResult.invalid(this.errorMessage)
      : isValid = false;
}

/// Model opsi jawaban kuis berbasis ID unik & flag boolean tegas (bukan index posisi).
class QuizOptionModel extends Equatable {
  final String id;
  final String text;
  final bool isCorrect;

  const QuizOptionModel({
    required this.id,
    required this.text,
    required this.isCorrect,
  });

  factory QuizOptionModel.fromMap(
    Map<String, dynamic> map, {
    required String fallbackId,
  }) {
    final rawId = (map['id'] ?? '').toString().trim();
    final rawText =
        (map['teks'] ?? map['text'] ?? map['label'] ?? '').toString().trim();
    final rawCorrect =
        map['apakah_benar'] ?? map['is_correct'] ?? map['isCorrect'];

    return QuizOptionModel(
      id: rawId.isNotEmpty ? rawId : fallbackId,
      text: rawText,
      isCorrect: QuizValueParser.parseBool(rawCorrect),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'teks': text,
      'apakah_benar': isCorrect,
    };
  }

  @override
  List<Object?> get props => [id, text, isCorrect];
}

/// Quiz entity model (SRS Section 3.4 - Kuis)
class QuizModel extends Equatable {
  final String id;
  final int level;
  final String judul;
  final String deskripsi;
  final String badgeTitle;
  final List<QuizQuestionModel> soal;

  const QuizModel({
    required this.id,
    this.level = 1,
    required this.judul,
    required this.deskripsi,
    this.badgeTitle = '',
    this.soal = const [],
  });

  factory QuizModel.fromFirestore(
    DocumentSnapshot doc, {
    List<QuizQuestionModel>? questions,
  }) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return QuizModel(
      id: doc.id,
      level: QuizValueParser.parseInt(data['level'], fallback: 1),
      judul: (data['judul'] ?? '').toString(),
      deskripsi: (data['deskripsi'] ?? '').toString(),
      badgeTitle: (data['badge_title'] ?? '').toString(),
      soal: questions ?? const [],
    );
  }

  factory QuizModel.fromJson(Map<String, dynamic> json) {
    final quizId = (json['id'] ?? '').toString();
    final rawSoal = json['soal'] as List<dynamic>? ?? const [];
    final questions = rawSoal
        .whereType<Map>()
        .map(
          (s) => QuizQuestionModel.fromJson(
            Map<String, dynamic>.from(s),
            quizId: quizId,
          ),
        )
        .toList();

    return QuizModel(
      id: quizId,
      level: QuizValueParser.parseInt(json['level'], fallback: 1),
      judul: (json['judul'] ?? '').toString(),
      deskripsi: (json['deskripsi'] ?? '').toString(),
      badgeTitle: (json['badge_title'] ?? '').toString(),
      soal: questions,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'level': level,
      'judul': judul,
      'deskripsi': deskripsi,
      'badge_title': badgeTitle,
      'jumlah_soal':
          soal.isNotEmpty ? soal.length : AppConstants.quizQuestionsPerLevel,
    };
  }

  QuizModel copyWith({
    String? id,
    int? level,
    String? judul,
    String? deskripsi,
    String? badgeTitle,
    List<QuizQuestionModel>? soal,
  }) {
    return QuizModel(
      id: id ?? this.id,
      level: level ?? this.level,
      judul: judul ?? this.judul,
      deskripsi: deskripsi ?? this.deskripsi,
      badgeTitle: badgeTitle ?? this.badgeTitle,
      soal: soal ?? this.soal,
    );
  }

  @override
  List<Object?> get props => [id, level, judul, deskripsi, badgeTitle, soal];
}

/// Quiz Question model (SRS Section 3.4 - SoalKuis)
/// Menggunakan daftar [QuizOptionModel] berbasis ID opsi & flag [isCorrect]
/// sehingga penilaian aman walaupun urutan soal maupun urutan opsi diacak.
class QuizQuestionModel extends Equatable {
  final String id;
  final String idKuis;
  final String pertanyaan;
  final List<QuizOptionModel> opsi;
  final String penjelasan;

  QuizQuestionModel({
    required this.id,
    required this.idKuis,
    required this.pertanyaan,
    List<QuizOptionModel>? opsi,
    List<String>? pilihan,
    int? jawabanBenar,
    required this.penjelasan,
  }) : opsi = List<QuizOptionModel>.unmodifiable(
          opsi ?? _buildLegacyOptions(pilihan ?? const [], jawabanBenar),
        );

  static String _defaultOptionId(int index) {
    if (index >= 0 && index < 26) {
      return 'opt_${String.fromCharCode(97 + index)}';
    }
    return 'opt_$index';
  }

  static List<QuizOptionModel> _buildLegacyOptions(
    List<String> pilihan,
    int? jawabanBenar,
  ) {
    return List<QuizOptionModel>.generate(pilihan.length, (index) {
      return QuizOptionModel(
        id: _defaultOptionId(index),
        text: pilihan[index].trim(),
        isCorrect: jawabanBenar != null && index == jawabanBenar,
      );
    });
  }

  static QuizQuestionModel _fromRawMap(
    Map<String, dynamic> map, {
    String? fallbackId,
    String? fallbackQuizId,
  }) {
    final questionId = ((map['id'] ?? fallbackId) ?? '').toString().trim();
    final rawQuizId = (map['id_kuis'] ?? '').toString().trim();
    final resolvedQuizId =
        rawQuizId.isNotEmpty ? rawQuizId : (fallbackQuizId ?? '');
    final pertanyaan = (map['pertanyaan'] ?? '').toString().trim();
    final penjelasan = (map['penjelasan'] ?? '').toString().trim();
    final explicitCorrectOptionId =
        (map['id_opsi_benar'] ?? '').toString().trim();

    List<QuizOptionModel> parsedOptions = [];

    final rawOpsi = map['opsi'];
    if (rawOpsi is List && rawOpsi.isNotEmpty) {
      final tempOptions = <QuizOptionModel>[];
      for (int i = 0; i < rawOpsi.length; i++) {
        final item = rawOpsi[i];
        if (item is Map) {
          tempOptions.add(
            QuizOptionModel.fromMap(
              Map<String, dynamic>.from(item),
              fallbackId: _defaultOptionId(i),
            ),
          );
        }
      }
      // Jika seluruh flag apakah_benar belum diset namun ada id_opsi_benar eksplisit
      final hasMarkedCorrect = tempOptions.any((o) => o.isCorrect);
      if (!hasMarkedCorrect && explicitCorrectOptionId.isNotEmpty) {
        parsedOptions = tempOptions
            .map(
              (o) => QuizOptionModel(
                id: o.id,
                text: o.text,
                isCorrect: o.id.trim() == explicitCorrectOptionId,
              ),
            )
            .toList();
      } else {
        parsedOptions = tempOptions;
      }
    } else {
      final rawPilihan = (map['pilihan'] as List<dynamic>? ?? const [])
          .map((e) => e.toString().trim())
          .toList();
      // Jangan pernah memberi default 0 jika jawaban_benar hilang/rusak!
      final parsedCorrectIndex =
          QuizValueParser.tryParseInt(map['jawaban_benar']);

      parsedOptions = List<QuizOptionModel>.generate(rawPilihan.length, (i) {
        final optId = _defaultOptionId(i);
        final bool isRight = explicitCorrectOptionId.isNotEmpty
            ? optId == explicitCorrectOptionId
            : (parsedCorrectIndex != null && i == parsedCorrectIndex);
        return QuizOptionModel(
          id: optId,
          text: rawPilihan[i],
          isCorrect: isRight,
        );
      });
    }

    return QuizQuestionModel(
      id: questionId,
      idKuis: resolvedQuizId,
      pertanyaan: pertanyaan,
      opsi: parsedOptions,
      penjelasan: penjelasan,
    );
  }

  factory QuizQuestionModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return _fromRawMap(data, fallbackId: doc.id);
  }

  factory QuizQuestionModel.fromJson(
    Map<String, dynamic> json, {
    String? quizId,
  }) {
    return _fromRawMap(json, fallbackQuizId: quizId);
  }

  factory QuizQuestionModel.fromMap(
    Map<String, dynamic> map, {
    String? quizId,
  }) {
    return _fromRawMap(map, fallbackQuizId: quizId);
  }

  /// Getter kompatibilitas teks pilihan berdasarkan urutan `opsi` saat ini.
  List<String> get pilihan =>
      opsi.map((o) => o.text).toList(growable: false);

  /// Getter kompatibilitas posisi opsi benar saat ini (-1 jika data tidak valid).
  int get jawabanBenar {
    final validSingle = correctOption;
    if (validSingle == null) return -1;
    return opsi.indexWhere((o) => o.id == validSingle.id);
  }

  /// Mengembalikan objek opsi yang benar HANYA jika tepat ada 1 opsi bertanda benar.
  QuizOptionModel? get correctOption {
    final matches = opsi.where((o) => o.isCorrect).toList();
    if (matches.length != 1) return null;
    return matches.first;
  }

  /// Mengembalikan ID opsi jawaban benar (null jika soal rusak / memiliki 0 atau >1 jawaban benar).
  String? get correctOptionId => correctOption?.id;

  /// Mencari opsi berdasarkan ID opsi yang telah dinormalisasi.
  QuizOptionModel? findOptionById(String? optionId) {
    if (optionId == null) return null;
    final target = optionId.trim();
    if (target.isEmpty) return null;
    for (final option in opsi) {
      if (option.id.trim() == target) {
        return option;
      }
    }
    return null;
  }

  /// Evaluasi tunggal apakah ID opsi yang dipilih pengguna merupakan jawaban yang benar.
  bool isOptionCorrect(String? selectedOptionId) {
    if (selectedOptionId == null) return false;
    final normalizedSelected = selectedOptionId.trim();
    if (normalizedSelected.isEmpty) return false;
    final rightId = correctOptionId;
    if (rightId == null) return false;
    return normalizedSelected == rightId.trim();
  }

  /// Mengembalikan salinan soal dengan urutan tampilan opsi diacak tanpa mengubah ID/kunci.
  QuizQuestionModel withShuffledOptions([Random? random]) {
    final shuffled = List<QuizOptionModel>.from(opsi)..shuffle(random);
    return QuizQuestionModel(
      id: id,
      idKuis: idKuis,
      pertanyaan: pertanyaan,
      opsi: shuffled,
      penjelasan: penjelasan,
    );
  }

  /// Memvalidasi struktur soal: minimal 3 opsi, tidak ada duplikat, dan tepat 1 jawaban benar.
  QuizQuestionValidationResult validate() {
    if (id.trim().isEmpty) {
      return const QuizQuestionValidationResult.invalid(
        'ID soal kosong.',
      );
    }
    if (pertanyaan.trim().isEmpty) {
      return QuizQuestionValidationResult.invalid(
        'Pertanyaan pada soal "$id" kosong.',
      );
    }
    if (opsi.length < 3) {
      return QuizQuestionValidationResult.invalid(
        'Soal "$id" hanya memiliki ${opsi.length} opsi (minimal 3 opsi).',
      );
    }

    final seenIds = <String>{};
    final seenTexts = <String>{};
    for (final opt in opsi) {
      final normId = opt.id.trim().toLowerCase();
      final normText = opt.text.trim().toLowerCase();
      if (normId.isEmpty) {
        return QuizQuestionValidationResult.invalid(
          'Soal "$id" memiliki opsi dengan ID kosong.',
        );
      }
      if (normText.isEmpty) {
        return QuizQuestionValidationResult.invalid(
          'Soal "$id" memiliki opsi "${opt.id}" dengan teks kosong.',
        );
      }
      if (!seenIds.add(normId)) {
        return QuizQuestionValidationResult.invalid(
          'Soal "$id" memiliki ID opsi duplikat "${opt.id}".',
        );
      }
      if (!seenTexts.add(normText)) {
        return QuizQuestionValidationResult.invalid(
          'Soal "$id" memiliki teks opsi duplikat "${opt.text}".',
        );
      }
    }

    final correctList = opsi.where((o) => o.isCorrect).toList();
    if (correctList.isEmpty) {
      return QuizQuestionValidationResult.invalid(
        'Soal "$id" tidak memiliki jawaban benar (0 opsi bertanda benar).',
      );
    }
    if (correctList.length > 1) {
      final ids = correctList.map((o) => o.id).join(', ');
      return QuizQuestionValidationResult.invalid(
        'Soal "$id" memiliki lebih dari satu jawaban benar (${correctList.length} opsi: $ids).',
      );
    }

    return const QuizQuestionValidationResult.valid();
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id_kuis': idKuis,
      'pertanyaan': pertanyaan,
      'opsi': opsi.map((o) => o.toMap()).toList(),
      'id_opsi_benar': correctOptionId,
      'pilihan': pilihan,
      'jawaban_benar': jawabanBenar,
      'penjelasan': penjelasan,
      'schema_version': 2,
    };
  }

  @override
  List<Object?> get props => [id, idKuis, pertanyaan, opsi, penjelasan];
}

/// Quiz Result model (SRS Section 3.4 - HasilKuis)
class QuizResultModel extends Equatable {
  final String id;
  final String idPengguna;
  final String idKuis;
  final String? judulKuis;
  final int skor;
  final int totalSoal;
  final DateTime waktuSelesai;

  const QuizResultModel({
    required this.id,
    required this.idPengguna,
    required this.idKuis,
    this.judulKuis,
    required this.skor,
    required this.totalSoal,
    required this.waktuSelesai,
  });

  factory QuizResultModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return QuizResultModel(
      id: doc.id,
      idPengguna: (data['id_pengguna'] ?? '').toString(),
      idKuis: (data['id_kuis'] ?? '').toString(),
      judulKuis: data['judul_kuis']?.toString(),
      skor: QuizValueParser.parseInt(data['skor'], fallback: 0),
      totalSoal: QuizValueParser.parseInt(
        data['total_soal'],
        fallback: AppConstants.quizQuestionsPerLevel,
      ),
      waktuSelesai:
          (data['waktu_selesai'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id_pengguna': idPengguna,
      'id_kuis': idKuis,
      'judul_kuis': judulKuis,
      'skor': skor,
      'total_soal': totalSoal,
      'apakah_lulus': isPassed,
      'waktu_selesai': Timestamp.fromDate(waktuSelesai),
    };
  }

  double get percentage => totalSoal > 0 ? (skor / totalSoal) * 100 : 0.0;

  /// Status kelulusan level berdasarkan konstanta terpusat [AppConstants.quizMinPassingPercentage].
  bool get isPassed => AppConstants.isQuizScorePassing(skor, totalSoal);

  /// Status nilai sempurna (100%).
  bool get isPerfect => skor == totalSoal && totalSoal > 0;

  @override
  List<Object?> get props => [id, idPengguna, idKuis, skor, totalSoal];
}

/// Model for user progress on a specific quiz level
class QuizLevelProgressModel extends Equatable {
  final String userId;
  final int level;
  final int highestScore;
  final bool isCompleted;
  final DateTime? completedAt;

  const QuizLevelProgressModel({
    required this.userId,
    required this.level,
    this.highestScore = 0,
    this.isCompleted = false,
    this.completedAt,
  });

  factory QuizLevelProgressModel.fromMap(Map<String, dynamic> map) {
    final parsedScore =
        QuizValueParser.parseInt(map['skor_tertinggi'], fallback: 0);
    final rawCompleted = QuizValueParser.parseBool(map['apakah_selesai']);
    final rawTimestamp = QuizValueParser.tryParseInt(map['waktu_selesai']);

    return QuizLevelProgressModel(
      userId: (map['id_pengguna'] ?? '').toString().trim(),
      level: QuizValueParser.parseInt(map['level'], fallback: 1),
      highestScore: parsedScore,
      isCompleted: rawCompleted ||
          AppConstants.isQuizScorePassing(
            parsedScore,
            AppConstants.quizQuestionsPerLevel,
          ),
      completedAt: rawTimestamp != null
          ? DateTime.fromMillisecondsSinceEpoch(rawTimestamp)
          : null,
    );
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id_pengguna': userId.trim(),
      'level': level,
      'skor_tertinggi': highestScore,
      'apakah_selesai': isCompleted ? 1 : 0,
      'waktu_selesai': completedAt?.millisecondsSinceEpoch,
    };
  }

  factory QuizLevelProgressModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    final parsedScore =
        QuizValueParser.parseInt(data['skor_tertinggi'], fallback: 0);
    final rawCompleted = QuizValueParser.parseBool(data['apakah_selesai']);

    DateTime? completedDate;
    final rawDate = data['waktu_selesai'];
    if (rawDate is Timestamp) {
      completedDate = rawDate.toDate();
    } else if (rawDate is num) {
      completedDate = DateTime.fromMillisecondsSinceEpoch(rawDate.toInt());
    }

    return QuizLevelProgressModel(
      userId: (data['id_pengguna'] ?? '').toString().trim(),
      level: QuizValueParser.parseInt(data['level'], fallback: 1),
      highestScore: parsedScore,
      isCompleted: rawCompleted ||
          AppConstants.isQuizScorePassing(
            parsedScore,
            AppConstants.quizQuestionsPerLevel,
          ),
      completedAt: completedDate,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id_pengguna': userId.trim(),
      'level': level,
      'skor_tertinggi': highestScore,
      'apakah_selesai': isCompleted,
      'waktu_selesai':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
    };
  }

  /// Menggabungkan dua rekaman progres secara monotonik agar level yang sudah
  /// selesai atau skor yang lebih tinggi tidak pernah tertimpa mundur.
  QuizLevelProgressModel mergeWith(QuizLevelProgressModel other) {
    final mergedHighest = max(highestScore, other.highestScore);
    final mergedCompleted = isCompleted ||
        other.isCompleted ||
        AppConstants.isQuizScorePassing(
          mergedHighest,
          AppConstants.quizQuestionsPerLevel,
        );
    final mergedCompletedAt = completedAt ?? other.completedAt;

    return QuizLevelProgressModel(
      userId: userId.isNotEmpty ? userId : other.userId,
      level: level,
      highestScore: mergedHighest,
      isCompleted: mergedCompleted,
      completedAt: mergedCompletedAt,
    );
  }

  @override
  List<Object?> get props => [userId, level, highestScore, isCompleted];
}

/// Model for badge / title achievement
class QuizBadgeModel extends Equatable {
  final int level;
  final String title;
  final String description;
  final bool isUnlocked;
  final DateTime? unlockedAt;

  const QuizBadgeModel({
    required this.level,
    required this.title,
    required this.description,
    this.isUnlocked = false,
    this.unlockedAt,
  });

  factory QuizBadgeModel.fromMap(Map<String, dynamic> map) {
    final lvl = QuizValueParser.parseInt(map['level'], fallback: 1);
    final rawTime = QuizValueParser.tryParseInt(map['waktu_diperoleh']);
    return QuizBadgeModel(
      level: lvl,
      title: (map['nama_lencana'] as String?)?.isNotEmpty == true
          ? map['nama_lencana'] as String
          : (AppConstants.quizLevelBadges[lvl] ?? 'Lencana Laut'),
      description: AppConstants.quizLevelDescriptions[lvl] ?? '',
      isUnlocked: true,
      unlockedAt:
          rawTime != null ? DateTime.fromMillisecondsSinceEpoch(rawTime) : null,
    );
  }

  Map<String, dynamic> toSqlite(String userId) {
    return {
      'id_pengguna': userId.trim(),
      'level': level,
      'nama_lencana': title,
      'waktu_diperoleh': unlockedAt?.millisecondsSinceEpoch ??
          DateTime.now().millisecondsSinceEpoch,
    };
  }

  factory QuizBadgeModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    final lvl = QuizValueParser.parseInt(data['level'], fallback: 1);
    DateTime? unlockedDate;
    final rawTime = data['waktu_diperoleh'];
    if (rawTime is Timestamp) {
      unlockedDate = rawTime.toDate();
    } else if (rawTime is num) {
      unlockedDate = DateTime.fromMillisecondsSinceEpoch(rawTime.toInt());
    }

    return QuizBadgeModel(
      level: lvl,
      title: (data['nama_lencana'] as String?)?.isNotEmpty == true
          ? data['nama_lencana'] as String
          : (AppConstants.quizLevelBadges[lvl] ?? 'Lencana Laut'),
      description: AppConstants.quizLevelDescriptions[lvl] ?? '',
      isUnlocked: true,
      unlockedAt: unlockedDate,
    );
  }

  Map<String, dynamic> toFirestore(String userId) {
    return {
      'id_pengguna': userId.trim(),
      'level': level,
      'nama_lencana': title,
      'waktu_diperoleh': unlockedAt != null
          ? Timestamp.fromDate(unlockedAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  @override
  List<Object?> get props => [level, title, isUnlocked, unlockedAt];
}
