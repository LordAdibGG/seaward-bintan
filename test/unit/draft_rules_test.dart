import 'package:flutter_test/flutter_test.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/data/models/draft_report_model.dart';

void main() {
  group('FR-13 & TC-52 & TC-57: Offline Draft Rules', () {
    test('draft max limit constant is exactly 20 per device (FR-13a)', () {
      expect(AppConstants.maxDraftsPerDevice, equals(20));
    });

    test('draft expiration constant is exactly 30 days (FR-13d)', () {
      expect(AppConstants.draftExpiryDays, equals(30));
    });

    test('draft marked expired if observation time > 30 days ago', () {
      final oldObservation = DateTime.now().subtract(const Duration(days: 31));
      final expiredDraft = DraftReportModel(
        id: 'draft_001',
        idBiota: 'biota_001',
        namaLokalBiota: 'Duyung',
        jumlahIndividu: 1,
        kondisi: 'sehat',
        latitude: 1.1,
        longitude: 104.2,
        waktuPengamatan: oldObservation,
        waktuSimpan: DateTime.now(),
        status: 'draf',
      );

      expect(expiredDraft.isExpired, isTrue);
    });

    test('recent draft is not expired', () {
      final recentObservation = DateTime.now().subtract(const Duration(days: 5));
      final validDraft = DraftReportModel(
        id: 'draft_002',
        idBiota: 'biota_001',
        namaLokalBiota: 'Duyung',
        jumlahIndividu: 2,
        kondisi: 'sehat',
        latitude: 1.1,
        longitude: 104.2,
        waktuPengamatan: recentObservation,
        waktuSimpan: DateTime.now(),
        status: 'draf',
      );

      expect(validDraft.isExpired, isFalse);
    });

    test('draft converts to and from sqlite map correctly', () {
      final now = DateTime.now();
      final draft = DraftReportModel(
        id: 'draft_003',
        idBiota: 'biota_002',
        namaLokalBiota: 'Penyu Hijau',
        jumlahIndividu: 3,
        kondisi: 'sehat',
        catatan: 'Terlihat di padang lamun',
        latitude: 1.05,
        longitude: 104.35,
        waktuPengamatan: now,
        waktuSimpan: now,
        status: 'draf',
      );

      final map = draft.toSqlite();
      expect(map['id'], equals('draft_003'));
      expect(map['nama_lokal_biota'], equals('Penyu Hijau'));
      expect(map['jumlah_individu'], equals(3));

      final restored = DraftReportModel.fromSqlite(map);
      expect(restored.id, equals(draft.id));
      expect(restored.namaLokalBiota, equals(draft.namaLokalBiota));
      expect(restored.latitude, equals(draft.latitude));
      expect(restored.longitude, equals(draft.longitude));
    });
  });
}
