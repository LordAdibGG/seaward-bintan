import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:seaward/core/services/local_database_service.dart';
import 'package:seaward/core/utils/image_utils.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/viewmodels/catalog_viewmodel.dart';
import 'package:seaward/viewmodels/report_viewmodel.dart';

void main() {
  group('Audit Regression Guards — Storage, State, Timezone & Web Cache', () {
    test('3 high-res compressed inline Base64 photos stay safely below Firestore 1 MiB limit', () async {
      final tempDir = await Directory.systemTemp.createTemp('seaward_img_audit');
      try {
        final synthetic = img.Image(width: 2000, height: 1500);
        for (int y = 0; y < synthetic.height; y += 2) {
          for (int x = 0; x < synthetic.width; x += 2) {
            synthetic.setPixelRgb(
              x,
              y,
              (x * 7) % 255,
              (y * 11) % 255,
              ((x + y) * 3) % 255,
            );
          }
        }
        final input = File('${tempDir.path}/raw.jpg')
          ..writeAsBytesSync(img.encodeJpg(synthetic, quality: 95));
        final output = await ImageUtils.compressAndStripExif(
          inputFile: input,
          targetPath: '${tempDir.path}/compressed.jpg',
        );

        final bytes = await output.readAsBytes();
        final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';

        expect(bytes.length, lessThanOrEqualTo(ImageUtils.maxInlineFirestorePhotoBytes));
        // 3 photos combined in LaporanPublik.url_foto must remain well under 1 MiB (1,048,576 bytes)
        expect(dataUri.length * 3, lessThan(900 * 1024));
      } finally {
        await tempDir.delete(recursive: true);
      }
    });

    test('CreateReportState.copyWith(clearSelectedBiota: true) clears selectedBiota', () {
      const biota = BiotaModel(
        id: 'biota_001',
        idKelompok: 'mamalia_laut',
        namaLokal: 'Dugong',
        namaIlmiah: 'Dugong dugon',
        ciriCiri: 'Mamalia laut herbivora',
        habitat: 'Padang lamun',
        penyebaran: 'Bintan',
        ancaman: 'Jaring insang',
        statusIucn: 'VU',
        statusPerlindungan: 'dilindungi',
        urlFoto: 'assets/images/biota_001.jpg',
        sumberRujukan: 'KKP',
      );

      final initial = CreateReportState(selectedBiota: biota, isUnknownBiota: false);
      expect(initial.selectedBiota, isNotNull);

      final cleared = initial.copyWith(clearSelectedBiota: true, isUnknownBiota: true);
      expect(cleared.selectedBiota, isNull);
      expect(cleared.isUnknownBiota, isTrue);
    });

    test('CatalogState.copyWith preserves favoriteIds when omitted', () {
      const initial = CatalogState(favoriteIds: ['biota_001', 'biota_002']);
      final updated = initial.copyWith(isLoading: true);
      expect(updated.favoriteIds, equals(['biota_001', 'biota_002']));
    });

    test('LocalDatabaseService memory/Web catalog cache supports upsert and filtering', () async {
      final db = LocalDatabaseService.forTesting();
      await db.upsertKatalogCache(const [
        BiotaModel(
          id: 'b1',
          idKelompok: 'mamalia_laut',
          namaLokal: 'Dugong',
          namaIlmiah: 'Dugong dugon',
          ciriCiri: 'Tubuh gelendong',
          habitat: 'Lamun',
          penyebaran: 'Bintan',
          ancaman: 'Jaring',
          statusIucn: 'VU',
          statusPerlindungan: 'dilindungi',
          urlFoto: 'assets/images/biota_001.jpg',
          sumberRujukan: 'KKP',
          statusPublikasi: 'terbit',
        ),
        BiotaModel(
          id: 'b2',
          idKelompok: 'reptil_laut',
          namaLokal: 'Penyu Sisik',
          namaIlmiah: 'Eretmochelys imbricata',
          ciriCiri: 'Paruh elang',
          habitat: 'Terumbu karang',
          penyebaran: 'Mapur',
          ancaman: 'Perburuan',
          statusIucn: 'CR',
          statusPerlindungan: 'dilindungi',
          urlFoto: 'assets/images/biota_002.jpg',
          sumberRujukan: 'IUCN',
          statusPublikasi: 'terbit',
        ),
      ]);

      final all = await db.getCachedKatalog();
      expect(all.length, equals(2));

      final filtered = await db.getCachedKatalog(
        query: 'penyu',
        statusIucn: 'CR',
      );
      expect(filtered.length, equals(1));
      expect(filtered.first.id, equals('b2'));
    });

    test('UserModel.fromMysqlJson converts UTC createdAt into local timezone', () {
      final user = UserModel.fromMysqlJson({
        'id': 1,
        'firebaseUid': 'uid_123',
        'nama': 'Adib',
        'email': 'adib@example.com',
        'role': 'admin',
        'statusAkun': 'aktif',
        'points': 40,
        'createdAt': '2026-12-09T05:00:00.000Z',
      });
      expect(user.waktuDaftar.isUtc, isFalse);
      expect(user.isAdmin, isTrue);
      expect(user.points, equals(40));
    });
  });
}
