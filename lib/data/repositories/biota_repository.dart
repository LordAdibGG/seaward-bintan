import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:seaward/core/services/local_database_service.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/data/services/connectivity_service.dart';
import 'package:seaward/data/services/firestore_service.dart';

abstract class IBiotaRepository {
  Future<List<BiotaModel>> getAllBiota();
  Future<List<BiotaModel>> getBiotaList({
    String? query,
    String? idKelompok,
    String? statusIucn,
    String? statusPerlindungan,
  });
  Future<BiotaModel?> getBiotaById(String id);
  Future<void> syncKatalog();
  Future<void> seedInitialDataIfEmpty();
  Future<void> toggleFavorite(String userId, String biotaId);
  Future<bool> isFavorite(String userId, String biotaId);
  Stream<List<String>> getUserFavorites(String userId);
}

class BiotaRepository implements IBiotaRepository {
  final IFirestoreService _firestoreService;
  final LocalDatabaseService _localDb;
  final IConnectivityService _connectivityService;

  BiotaRepository({
    IFirestoreService? firestoreService,
    LocalDatabaseService? localDb,
    IConnectivityService? connectivityService,
  })  : _firestoreService = firestoreService ?? FirestoreService(),
        _localDb = localDb ?? LocalDatabaseService.instance,
        _connectivityService = connectivityService ?? ConnectivityService();

  @override
  Future<List<BiotaModel>> getAllBiota() async {
    return await getBiotaList();
  }

  @override
  Future<List<BiotaModel>> getBiotaList({
    String? query,
    String? idKelompok,
    String? statusIucn,
    String? statusPerlindungan,
  }) async {
    final isUnfiltered = (query == null || query.trim().isEmpty) &&
        (idKelompok == null || idKelompok.isEmpty || idKelompok == 'semua') &&
        (statusIucn == null || statusIucn.isEmpty || statusIucn == 'semua') &&
        (statusPerlindungan == null || statusPerlindungan.isEmpty || statusPerlindungan == 'semua');

    var cached = await _localDb.getCachedKatalog(
      query: query,
      idKelompok: idKelompok,
      statusIucn: statusIucn,
      statusPerlindungan: statusPerlindungan,
    );

    // Auto-seed if empty or incomplete (< 14 items)
    if (isUnfiltered && cached.length < 14) {
      await seedInitialDataIfEmpty();
      cached = await _localDb.getCachedKatalog();
    } else if (cached.isEmpty) {
      final isOnline = await _connectivityService.isConnected;
      if (isOnline) {
        await syncKatalog();
        cached = await _localDb.getCachedKatalog(
          query: query,
          idKelompok: idKelompok,
          statusIucn: statusIucn,
          statusPerlindungan: statusPerlindungan,
        );
      }
      if (cached.isEmpty) {
        await seedInitialDataIfEmpty();
        cached = await _localDb.getCachedKatalog(
          query: query,
          idKelompok: idKelompok,
          statusIucn: statusIucn,
          statusPerlindungan: statusPerlindungan,
        );
      }
    }

    return cached;
  }

  @override
  Future<BiotaModel?> getBiotaById(String id) async {
    final list = await _localDb.getCachedKatalog();
    final match = list.where((b) => b.id == id);
    if (match.isNotEmpty) return match.first;

    // Fallback to firestore
    return await _firestoreService.getBiotaById(id);
  }

  /// Incremental sync per FR-23 & NFR-22
  @override
  Future<void> syncKatalog() async {
    final isOnline = await _connectivityService.isConnected;
    if (!isOnline) return;

    final lastSync = await _localDb.getLastSyncTimestamp('katalog_cache') ?? 0;
    final updates = await _firestoreService.getIncrementalBiotaUpdates(lastSync);

    if (updates.isNotEmpty) {
      await _localDb.upsertKatalogCache(updates);
      await _localDb.setLastSyncTimestamp(
        'katalog_cache',
        DateTime.now().millisecondsSinceEpoch,
      );
    }
  }

  /// Seeds minimum 10 biota catalog entries if Firestore / cache is empty (SRS Section 10)
  @override
  Future<void> seedInitialDataIfEmpty() async {
    final cached = await _localDb.getCachedKatalog();
    final bool needsUpdate = cached.isEmpty ||
        cached.length < 14 ||
        cached.any((b) =>
            b.urlFoto.contains('upload.wikimedia.org') ||
            b.urlFoto.contains('unsplash.com') ||
            b.urlFoto.isEmpty ||
            (b.id == 'biota_012' && b.statusIucn != 'DD') ||
            (b.id == 'biota_014' && b.statusIucn != 'NE'));
    if (!needsUpdate) return;

    try {
      final jsonStr = await rootBundle.loadString('assets/data/seed_biota.json');
      final List<dynamic> list = jsonDecode(jsonStr);
      final biotaList = list.map((item) => BiotaModel.fromJson(item)).toList();

      await _localDb.upsertKatalogCache(biotaList);
      for (final biota in biotaList) {
        try {
          await _firestoreService.adminUpsertBiota(biota);
        } catch (_) {}
      }
    } catch (_) {}
  }

  @override
  Future<void> toggleFavorite(String userId, String biotaId) async {
    await _firestoreService.toggleFavoriteBiota(userId, biotaId);
  }

  @override
  Future<bool> isFavorite(String userId, String biotaId) async {
    return await _firestoreService.isBiotaFavorite(userId, biotaId);
  }

  @override
  Stream<List<String>> getUserFavorites(String userId) {
    return _firestoreService.getUserFavoritesStream(userId);
  }
}
