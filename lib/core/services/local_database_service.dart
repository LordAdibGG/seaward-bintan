import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/data/models/draft_report_model.dart';
import 'package:seaward/data/models/quiz_model.dart';

/// SQLite Database Service for Offline-First Support (Android + Web Safe)
/// Implements cache, draft queue (max 20), report status tracking, and 10-level quiz progress.
class LocalDatabaseService {
  LocalDatabaseService._internal({bool useMemoryOnly = false})
      : _useMemoryOnly = useMemoryOnly || kIsWeb;

  /// Konstruktor khusus pengujian unit agar persistensi lokal dapat diuji
  /// tanpa ketergantungan binary native SQLite pada Dart VM test runner.
  factory LocalDatabaseService.forTesting({
    Map<String, QuizLevelProgressModel>? sharedProgressStore,
    Map<String, QuizBadgeModel>? sharedBadgeStore,
  }) {
    final service = LocalDatabaseService._internal(useMemoryOnly: true);
    if (sharedProgressStore != null) {
      service._memoryProgressStore = sharedProgressStore;
    }
    if (sharedBadgeStore != null) {
      service._memoryBadgeStore = sharedBadgeStore;
    }
    return service;
  }

  static final LocalDatabaseService instance = LocalDatabaseService._internal();

  /// Versi skema SQLite dinaikkan ke v2 untuk memigrasi progres & mereset cache kuis lama yang rusak.
  static const int databaseSchemaVersion = 2;

  final bool _useMemoryOnly;
  Database? _database;
  Future<Database>? _initializingFuture;

  // Penyimpanan fallback aman untuk platform Web (di mana sqflite tidak didukung secara native)
  // maupun pengujian unit.
  Map<String, QuizLevelProgressModel> _memoryProgressStore = {};
  Map<String, QuizBadgeModel> _memoryBadgeStore = {};
  final Map<String, BiotaModel> _memoryKatalogStore = {};

  String _progressKey(String userId, int level) => '${userId.trim()}::$level';
  String _badgeKey(String userId, int level) => '${userId.trim()}::$level';

  Future<Database> get database async {
    if (_useMemoryOnly) {
      throw UnsupportedError(
        'SQLite native tidak digunakan pada mode Web/Memory.',
      );
    }
    if (_database != null) return _database!;
    _initializingFuture ??= _initDatabase();
    _database = await _initializingFuture!;
    return _database!;
  }

  Future<void> initialize() async {
    if (_useMemoryOnly) return;
    await database;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'seaward_local.db');

    return await openDatabase(
      path,
      version: databaseSchemaVersion,
      onConfigure: (db) async {
        // Aktifkan penegakan FOREIGN KEY ON DELETE CASCADE di SQLite
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onDowngrade: onDatabaseDowngradeDelete,
      onOpen: _onOpen,
    );
  }

  Future<void> _onOpen(Database db) async {
    await _ensureQuizTables(db);
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_draf_foto_id_draft ON draf_foto (id_draft)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_katalog_filter ON katalog_cache (dihapus, status_publikasi, id_kelompok)',
    );
  }

  Future<void> _ensureQuizTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS progres_level_kuis (
        id_pengguna TEXT NOT NULL,
        level INTEGER NOT NULL,
        skor_tertinggi INTEGER NOT NULL DEFAULT 0,
        apakah_selesai INTEGER NOT NULL DEFAULT 0,
        waktu_selesai INTEGER,
        PRIMARY KEY (id_pengguna, level)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS lencana_pengguna (
        id_pengguna TEXT NOT NULL,
        level INTEGER NOT NULL,
        nama_lencana TEXT NOT NULL,
        waktu_diperoleh INTEGER,
        PRIMARY KEY (id_pengguna, level)
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    await _ensureQuizTables(db);

    if (oldVersion < 2) {
      // 1. Bersihkan baris progres kuis yatim/rusak dari versi lama
      await db.delete(
        'progres_level_kuis',
        where:
            "id_pengguna IS NULL OR TRIM(id_pengguna) = '' OR level < 1 OR level > ?",
        whereArgs: [AppConstants.quizTotalLevels],
      );

      // 2. Sinkronkan status selesai untuk pengguna yang sudah mencapai skor lulus minimum
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await db.rawUpdate(
        '''
        UPDATE progres_level_kuis
        SET apakah_selesai = 1,
            waktu_selesai = COALESCE(waktu_selesai, ?)
        WHERE skor_tertinggi >= ?
        ''',
        [nowMs, AppConstants.quizMinPassingScore],
      );

      // 3. Reset penanda sinkronisasi kuis lama agar data seed v2 yang valid dimuat ulang
      try {
        await db.delete(
          'sinkron_terakhir',
          where: "nama_tabel IN ('Kuis', 'SoalKuis')",
        );
      } catch (_) {}
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await _ensureQuizTables(db);
    // 1. Katalog Cache (FR-23)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS katalog_cache (
        id TEXT PRIMARY KEY,
        id_kelompok TEXT,
        nama_lokal TEXT,
        nama_ilmiah TEXT,
        ciri_ciri TEXT,
        habitat TEXT,
        penyebaran TEXT,
        ancaman TEXT,
        status_iucn TEXT,
        status_perlindungan TEXT,
        url_foto TEXT,
        sumber_rujukan TEXT,
        status_publikasi TEXT,
        waktu_diubah INTEGER,
        dihapus INTEGER DEFAULT 0
      )
    ''');

    // 2. Draf Laporan (FR-13)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS draf_laporan (
        id TEXT PRIMARY KEY,
        id_biota TEXT,
        nama_lokal_biota TEXT,
        jumlah_individu INTEGER,
        kondisi TEXT,
        catatan TEXT,
        latitude REAL,
        longitude REAL,
        waktu_pengamatan INTEGER,
        waktu_simpan INTEGER,
        status TEXT DEFAULT 'draf',
        retry_count INTEGER DEFAULT 0,
        error_message TEXT
      )
    ''');

    // 3. Draf Foto (FR-13)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS draf_foto (
        id TEXT PRIMARY KEY,
        id_draft TEXT,
        local_path TEXT,
        urutan INTEGER,
        FOREIGN KEY (id_draft) REFERENCES draf_laporan(id) ON DELETE CASCADE
      )
    ''');

    // 4. Status Laporan Terakhir for in-app notification detection (FR-17)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS status_laporan_terakhir (
        id_laporan TEXT PRIMARY KEY,
        status TEXT,
        waktu_diperbarui INTEGER
      )
    ''');

    // 5. Sinkron Terakhir (Incremental sync timestamp)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sinkron_terakhir (
        nama_tabel TEXT PRIMARY KEY,
        timestamp_terakhir INTEGER
      )
    ''');
  }

  // ==========================================
  // DRAFT REPORT OPERATIONS (FR-13)
  // ==========================================

  Future<bool> saveDraft(DraftReportModel draft, List<String> photoPaths) async {
    if (_useMemoryOnly) return false;
    final db = await database;

    final count = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM draf_laporan WHERE status != ?',
            ['kedaluwarsa'],
          ),
        ) ??
        0;

    if (count >= AppConstants.maxDraftsPerDevice) {
      throw Exception(
        'Batas draft lokal tercapai (maksimal 20 draft per perangkat). Hapus draft lama terlebih dahulu.',
      );
    }

    return await db.transaction((txn) async {
      await txn.insert(
        'draf_laporan',
        draft.toSqlite(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      for (int i = 0; i < photoPaths.length; i++) {
        final photoId = '${draft.id}_photo_$i';
        await txn.insert(
          'draf_foto',
          {
            'id': photoId,
            'id_draft': draft.id,
            'local_path': photoPaths[i],
            'urutan': i,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      return true;
    });
  }

  Future<List<DraftReportModel>> getAllDrafts() async {
    if (_useMemoryOnly) return [];
    final db = await database;
    final List<Map<String, dynamic>> draftMaps = await db.query(
      'draf_laporan',
      orderBy: 'waktu_simpan DESC',
    );

    final List<DraftReportModel> drafts = [];
    for (final dMap in draftMaps) {
      final draftId = dMap['id'] as String;
      final photoMaps = await db.query(
        'draf_foto',
        where: 'id_draft = ?',
        whereArgs: [draftId],
        orderBy: 'urutan ASC',
      );

      final photos =
          photoMaps.map((p) => DraftPhotoModel.fromSqlite(p)).toList();
      drafts.add(DraftReportModel.fromSqlite(dMap, photos: photos));
    }
    return drafts;
  }

  Future<int> deleteDraft(String draftId) async {
    if (_useMemoryOnly) return 0;
    final db = await database;
    return await db.transaction((txn) async {
      await txn.delete('draf_foto', where: 'id_draft = ?', whereArgs: [draftId]);
      return await txn
          .delete('draf_laporan', where: 'id = ?', whereArgs: [draftId]);
    });
  }

  Future<int> updateDraftStatus(
    String draftId,
    String status, {
    String? errorMessage,
    int? retryCount,
  }) async {
    if (_useMemoryOnly) return 0;
    final db = await database;
    final values = <String, dynamic>{
      'status': status,
    };
    if (errorMessage != null) values['error_message'] = errorMessage;
    if (retryCount != null) values['retry_count'] = retryCount;

    return await db.update(
      'draf_laporan',
      values,
      where: 'id = ?',
      whereArgs: [draftId],
    );
  }

  // ==========================================
  // CATALOG CACHE OPERATIONS (FR-23)
  // ==========================================

  Future<void> upsertKatalogCache(List<BiotaModel> items) async {
    for (final item in items) {
      if (item.dihapus || item.statusPublikasi != 'terbit') {
        _memoryKatalogStore.remove(item.id);
      } else {
        _memoryKatalogStore[item.id] = item;
      }
    }
    if (_useMemoryOnly) return;
    final db = await database;
    final batch = db.batch();
    for (final item in items) {
      if (item.dihapus || item.statusPublikasi != 'terbit') {
        batch.delete('katalog_cache', where: 'id = ?', whereArgs: [item.id]);
      } else {
        batch.insert(
          'katalog_cache',
          item.toSqlite(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    }
    await batch.commit(noResult: true);
  }

  Future<List<BiotaModel>> getCachedKatalog({
    String? query,
    String? idKelompok,
    String? statusIucn,
    String? statusPerlindungan,
  }) async {
    if (_useMemoryOnly) {
      final q = query?.trim().toLowerCase() ?? '';
      return _memoryKatalogStore.values.where((b) {
        if (b.dihapus || b.statusPublikasi != 'terbit') return false;
        if (q.isNotEmpty &&
            !b.namaLokal.toLowerCase().contains(q) &&
            !b.namaIlmiah.toLowerCase().contains(q)) {
          return false;
        }
        if (idKelompok != null &&
            idKelompok.isNotEmpty &&
            idKelompok != 'semua' &&
            b.idKelompok != idKelompok) {
          return false;
        }
        if (statusIucn != null &&
            statusIucn.isNotEmpty &&
            statusIucn != 'semua' &&
            b.statusIucn != statusIucn) {
          return false;
        }
        if (statusPerlindungan != null &&
            statusPerlindungan.isNotEmpty &&
            statusPerlindungan != 'semua' &&
            b.statusPerlindungan != statusPerlindungan) {
          return false;
        }
        return true;
      }).toList()
        ..sort((a, b) => a.namaLokal.compareTo(b.namaLokal));
    }
    final db = await database;
    String whereClause = 'dihapus = 0 AND status_publikasi = ?';
    List<dynamic> whereArgs = ['terbit'];

    if (query != null && query.trim().isNotEmpty) {
      whereClause += ' AND (nama_lokal LIKE ? OR nama_ilmiah LIKE ?)';
      final q = '%${query.trim()}%';
      whereArgs.addAll([q, q]);
    }

    if (idKelompok != null && idKelompok.isNotEmpty && idKelompok != 'semua') {
      whereClause += ' AND id_kelompok = ?';
      whereArgs.add(idKelompok);
    }

    if (statusIucn != null && statusIucn.isNotEmpty && statusIucn != 'semua') {
      whereClause += ' AND status_iucn = ?';
      whereArgs.add(statusIucn);
    }

    if (statusPerlindungan != null &&
        statusPerlindungan.isNotEmpty &&
        statusPerlindungan != 'semua') {
      whereClause += ' AND status_perlindungan = ?';
      whereArgs.add(statusPerlindungan);
    }

    final maps = await db.query(
      'katalog_cache',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'nama_lokal ASC',
    );

    return maps.map((m) => BiotaModel.fromSqlite(m)).toList();
  }

  Future<int?> getLastSyncTimestamp(String tableName) async {
    if (_useMemoryOnly) return null;
    final db = await database;
    final maps = await db.query(
      'sinkron_terakhir',
      where: 'nama_tabel = ?',
      whereArgs: [tableName],
    );
    if (maps.isEmpty) return null;
    return maps.first['timestamp_terakhir'] as int?;
  }

  Future<void> setLastSyncTimestamp(String tableName, int timestamp) async {
    if (_useMemoryOnly) return;
    final db = await database;
    await db.insert(
      'sinkron_terakhir',
      {
        'nama_tabel': tableName,
        'timestamp_terakhir': timestamp,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ==========================================
  // STATUS TRACKING FOR IN-APP NOTIFICATION (FR-17)
  // ==========================================

  Future<String?> getKnownReportStatus(String reportId) async {
    if (_useMemoryOnly) return null;
    final db = await database;
    final maps = await db.query(
      'status_laporan_terakhir',
      where: 'id_laporan = ?',
      whereArgs: [reportId],
    );
    if (maps.isEmpty) return null;
    return maps.first['status'] as String?;
  }

  Future<void> setKnownReportStatus(String reportId, String status) async {
    if (_useMemoryOnly) return;
    final db = await database;
    await db.insert(
      'status_laporan_terakhir',
      {
        'id_laporan': reportId,
        'status': status,
        'waktu_diperbarui': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ==========================================
  // QUIZ LEVEL PROGRESS & BADGES (10 Levels)
  // ==========================================

  /// Menyimpan progres level secara monotonik: skor tertinggi dan status selesai
  /// yang sudah tercapai tidak akan pernah tertimpa mundur oleh data lama.
  Future<void> saveQuizLevelProgress(QuizLevelProgressModel progress) async {
    final normalizedUserId = progress.userId.trim();
    if (normalizedUserId.isEmpty) return;

    final normalizedProgress = QuizLevelProgressModel(
      userId: normalizedUserId,
      level: progress.level,
      highestScore: progress.highestScore,
      isCompleted: progress.isCompleted ||
          AppConstants.isQuizScorePassing(
            progress.highestScore,
            AppConstants.quizQuestionsPerLevel,
          ),
      completedAt: progress.completedAt,
    );

    final memKey = _progressKey(normalizedUserId, normalizedProgress.level);
    final prevMem = _memoryProgressStore[memKey];
    final mergedForMem = prevMem != null
        ? prevMem.mergeWith(normalizedProgress)
        : normalizedProgress;
    _memoryProgressStore[memKey] = mergedForMem;

    if (_useMemoryOnly) return;

    final db = await database;
    await db.transaction((txn) async {
      final existingRows = await txn.query(
        'progres_level_kuis',
        where: 'id_pengguna = ? AND level = ?',
        whereArgs: [normalizedUserId, normalizedProgress.level],
      );

      QuizLevelProgressModel finalProgress = mergedForMem;
      if (existingRows.isNotEmpty) {
        final existing = QuizLevelProgressModel.fromMap(existingRows.first);
        finalProgress = existing.mergeWith(mergedForMem);
      }

      _memoryProgressStore[memKey] = finalProgress;

      await txn.insert(
        'progres_level_kuis',
        finalProgress.toSqlite(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<List<QuizLevelProgressModel>> getQuizLevelProgressList(
    String userId,
  ) async {
    final normalizedUserId = userId.trim();
    if (normalizedUserId.isEmpty) return [];

    if (_useMemoryOnly) {
      final list = _memoryProgressStore.values
          .where((p) => p.userId == normalizedUserId)
          .toList()
        ..sort((a, b) => a.level.compareTo(b.level));
      return list;
    }

    final db = await database;
    final maps = await db.query(
      'progres_level_kuis',
      where: 'id_pengguna = ?',
      whereArgs: [normalizedUserId],
      orderBy: 'level ASC',
    );
    final result = maps.map((m) => QuizLevelProgressModel.fromMap(m)).toList();
    for (final item in result) {
      _memoryProgressStore[_progressKey(normalizedUserId, item.level)] = item;
    }
    return result;
  }

  Future<QuizLevelProgressModel?> getQuizLevelProgress(
    String userId,
    int level,
  ) async {
    final normalizedUserId = userId.trim();
    if (normalizedUserId.isEmpty) return null;

    if (_useMemoryOnly) {
      return _memoryProgressStore[_progressKey(normalizedUserId, level)];
    }

    final db = await database;
    final maps = await db.query(
      'progres_level_kuis',
      where: 'id_pengguna = ? AND level = ?',
      whereArgs: [normalizedUserId, level],
    );
    if (maps.isEmpty) return null;
    final model = QuizLevelProgressModel.fromMap(maps.first);
    _memoryProgressStore[_progressKey(normalizedUserId, level)] = model;
    return model;
  }

  Future<void> saveQuizBadge(String userId, QuizBadgeModel badge) async {
    final normalizedUserId = userId.trim();
    if (normalizedUserId.isEmpty) return;

    _memoryBadgeStore[_badgeKey(normalizedUserId, badge.level)] = badge;
    if (_useMemoryOnly) return;

    final db = await database;
    await db.insert(
      'lencana_pengguna',
      badge.toSqlite(normalizedUserId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<QuizBadgeModel>> getUserQuizBadges(String userId) async {
    final normalizedUserId = userId.trim();
    if (normalizedUserId.isEmpty) return [];

    if (_useMemoryOnly) {
      final list = _memoryBadgeStore.entries
          .where((e) => e.key.startsWith('$normalizedUserId::'))
          .map((e) => e.value)
          .toList()
        ..sort((a, b) => a.level.compareTo(b.level));
      return list;
    }

    final db = await database;
    final maps = await db.query(
      'lencana_pengguna',
      where: 'id_pengguna = ?',
      whereArgs: [normalizedUserId],
      orderBy: 'level ASC',
    );
    final result = maps.map((m) => QuizBadgeModel.fromMap(m)).toList();
    for (final b in result) {
      _memoryBadgeStore[_badgeKey(normalizedUserId, b.level)] = b;
    }
    return result;
  }

  /// Clear all user-specific data on logout or account deletion
  Future<void> clearUserData() async {
    _memoryProgressStore.clear();
    _memoryBadgeStore.clear();
    if (_useMemoryOnly) return;

    final db = await database;
    // Hapus berkas foto draf tersimpan di disk sebelum membersihkan tabel
    try {
      final photoRows = await db.query('draf_foto', columns: ['local_path']);
      for (final row in photoRows) {
        final pathStr = row['local_path']?.toString();
        if (pathStr != null && pathStr.contains('seaward_draft_photos')) {
          final f = File(pathStr);
          if (f.existsSync()) {
            try {
              await f.delete();
            } catch (_) {}
          }
        }
      }
    } catch (_) {}

    await db.delete('draf_foto');
    await db.delete('draf_laporan');
    await db.delete('status_laporan_terakhir');
    await db.delete('progres_level_kuis');
    await db.delete('lencana_pengguna');
  }
}
