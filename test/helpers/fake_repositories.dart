import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/data/models/report_model.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/data/repositories/auth_repository.dart';
import 'package:seaward/data/repositories/biota_repository.dart';
import 'package:seaward/data/repositories/report_repository.dart';
import 'package:seaward/data/services/location_service.dart';

class FakeAuthRepository implements IAuthRepository {
  @override
  Stream<User?> get authStateChanges => Stream.value(null);

  @override
  User? get currentUser => null;

  @override
  List<String> get currentLinkedProviders => const ['password'];

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String background = 'umum',
    required bool agreedToPrivacyPolicy,
  }) async {
    return UserModel(
      id: 'fake_uid',
      nama: name,
      email: email,
      nomorTelepon: phone,
      latarBelakang: background,
      peran: 'pengguna',
      statusAkun: 'aktif',
      waktuDaftar: DateTime.now(),
    );
  }

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    return UserModel(
      id: 'fake_uid',
      nama: 'Pengguna Uji',
      email: email,
      peran: 'pengguna',
      statusAkun: 'aktif',
      waktuDaftar: DateTime.now(),
    );
  }

  @override
  Future<UserModel> loginWithGoogle({
    String background = 'umum',
  }) async {
    return UserModel(
      id: 'fake_google_uid',
      nama: 'Pengguna Google',
      email: 'google@seaward.id',
      peran: 'pengguna',
      statusAkun: 'aktif',
      authProviders: const ['google.com'],
      waktuDaftar: DateTime.now(),
    );
  }

  @override
  Future<UserModel> linkGoogleAccount() async {
    return UserModel(
      id: 'fake_uid',
      nama: 'Pengguna Uji',
      email: 'uji@seaward.id',
      peran: 'pengguna',
      statusAkun: 'aktif',
      authProviders: const ['password', 'google.com'],
      waktuDaftar: DateTime.now(),
    );
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> logout() async {}

  @override
  Future<UserModel?> getCurrentUserProfile() async {
    return null;
  }

  @override
  Future<void> updateProfile({
    required String name,
    String? phone,
    required String background,
  }) async {}

  @override
  Future<void> deleteAccount({required String password}) async {}
}

class FakeBiotaRepository implements IBiotaRepository {
  final List<BiotaModel> sampleList = [
    const BiotaModel(
      id: 'dugong_1',
      idKelompok: 'mamalia_laut',
      namaLokal: 'Dugong',
      namaIlmiah: 'Dugong dugon',
      ciriCiri: 'Tubuh berbentuk gelendong, sirip depan seperti dayung',
      habitat: 'Padang lamun perairan dangkal',
      penyebaran: 'Pesisir timur Bintan, Teluk Sebong',
      ancaman: 'Kerusakan padang lamun, jaring insang',
      statusIucn: 'VU',
      statusPerlindungan: 'Dilindungi Penuh',
      urlFoto: 'https://images.unsplash.com/photo-1544551763-46a013bb70d5',
      sumberRujukan: 'Permen LHK No. P.106/2018',
      statusPublikasi: 'terbit',
    ),
    const BiotaModel(
      id: 'penyu_1',
      idKelompok: 'reptil_laut',
      namaLokal: 'Penyu Sisik',
      namaIlmiah: 'Eretmochelys imbricata',
      ciriCiri: 'Paruh melengkung tajam mirip elang',
      habitat: 'Terumbu karang dan pantai berpasir',
      penyebaran: 'Lagoi, Pulau Mapur, Trikora',
      ancaman: 'Perburuan karapas, pencurian telur',
      statusIucn: 'CR',
      statusPerlindungan: 'Dilindungi Penuh',
      urlFoto: 'https://images.unsplash.com/photo-1544551763-46a013bb70d5',
      sumberRujukan: 'IUCN Red List 2024',
      statusPublikasi: 'terbit',
    ),
  ];

  @override
  Future<List<BiotaModel>> getAllBiota() async {
    return sampleList;
  }

  @override
  Future<List<BiotaModel>> getBiotaList({
    String? query,
    String? idKelompok,
    String? statusIucn,
    String? statusPerlindungan,
  }) async {
    return sampleList;
  }

  @override
  Future<BiotaModel?> getBiotaById(String id) async {
    return sampleList.firstWhere((b) => b.id == id, orElse: () => sampleList.first);
  }

  @override
  Future<void> syncKatalog() async {}

  @override
  Future<void> seedInitialDataIfEmpty() async {}

  @override
  Future<void> toggleFavorite(String userId, String biotaId) async {}

  @override
  Future<bool> isFavorite(String userId, String biotaId) async => false;

  @override
  Stream<List<String>> getUserFavorites(String userId) => Stream.value([]);
}

class FakeReportRepository implements IReportRepository {
  @override
  Future<({String reportId, bool savedAsDraft})> submitReport({
    required String userId,
    String? idBiota,
    String? namaLokalBiota,
    required int jumlahIndividu,
    required String kondisi,
    String? catatan,
    required double latitude,
    required double longitude,
    required DateTime waktuPengamatan,
    required List<File> photoFiles,
    void Function(double progress)? onUploadProgress,
  }) async => (reportId: 'fake_report_id', savedAsDraft: false);

  @override
  Future<List<dynamic>> getUserReportsAndDrafts(String userId) async => [];

  @override
  Stream<List<PublicReportModel>> getPublicReportsStream() => Stream.value([]);

  @override
  Stream<List<ReportModel>> getAdminReportsStream({String? statusFilter}) => Stream.value([]);

  @override
  Future<ExactLocationModel?> getExactLocation(String reportId) async => null;

  @override
  Future<List<ReportPhotoModel>> getReportPhotos(String reportId) async => [];

  @override
  Future<void> verifyReport({
    required String reportId,
    required String adminId,
    required ReportModel originalReport,
    required List<String> photoUrls,
    String? correctedBiotaId,
    String? correctedBiotaName,
    required bool br11PhotoConfirmed,
  }) async {}

  @override
  Future<void> rejectReport({
    required String reportId,
    required String adminId,
    required String reason,
    String? reporterUserId,
  }) async {}

  @override
  Future<void> revokeReport({
    required String reportId,
    required String adminId,
    required String reason,
    String? reporterUserId,
  }) async {}

  @override
  Future<void> deleteReport({
    required String reportId,
    required String userId,
    required String status,
    bool isDraft = false,
  }) async {}

  @override
  Future<int> getTodayDailyQuota(String userId) async => 0;
}

class FakeLocationService implements ILocationService {
  @override
  Future<LocationResult?> getCurrentGpsLocation() async {
    return const LocationResult(
      latitude: 1.15,
      longitude: 104.35,
      isFromGps: true,
      isInBintan: true,
    );
  }

  @override
  LocationResult createManualLocation(double latitude, double longitude) {
    return LocationResult(
      latitude: latitude,
      longitude: longitude,
      isFromGps: false,
      isInBintan: true,
    );
  }

  @override
  Future<bool> checkAndRequestPermission() async => true;
}
