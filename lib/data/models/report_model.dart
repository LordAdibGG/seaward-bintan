import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:seaward/core/utils/grid_calculator.dart';

/// Report entity model (SRS Section 3.4 - LaporanBiota)
class ReportModel extends Equatable {
  final String id;
  final String? idPengguna; // null after user account deletion (FR-39 anonymization)
  final String? idBiota;    // null if "Belum diketahui"
  final int jumlahIndividu;
  final String kondisi;
  final String? catatan;
  final int kisiLintang;    // BR-04: round(lat * 10)
  final int kisiBujur;      // BR-04: round(lng * 10)
  final DateTime waktuPengamatan;
  final DateTime? waktuLapor;
  final String statusVerifikasi; // menunggu, terverifikasi, ditolak
  final String? alasanPenolakan;
  final String? idVerifikator;
  final DateTime? waktuVerifikasi;

  const ReportModel({
    required this.id,
    this.idPengguna,
    this.idBiota,
    required this.jumlahIndividu,
    required this.kondisi,
    this.catatan,
    required this.kisiLintang,
    required this.kisiBujur,
    required this.waktuPengamatan,
    this.waktuLapor,
    this.statusVerifikasi = 'menunggu',
    this.alasanPenolakan,
    this.idVerifikator,
    this.waktuVerifikasi,
  });

  factory ReportModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return ReportModel(
      id: doc.id,
      idPengguna: data['id_pengguna'],
      idBiota: data['id_biota'],
      jumlahIndividu: (data['jumlah_individu'] as num?)?.toInt() ?? 1,
      kondisi: data['kondisi']?.toString() ?? 'sehat',
      catatan: data['catatan']?.toString(),
      kisiLintang: (data['kisi_lintang'] as num?)?.toInt() ?? 0,
      kisiBujur: (data['kisi_bujur'] as num?)?.toInt() ?? 0,
      waktuPengamatan: (data['waktu_pengamatan'] as Timestamp?)?.toDate() ?? DateTime.now(),
      waktuLapor: (data['waktu_lapor'] as Timestamp?)?.toDate(),
      statusVerifikasi: data['status_verifikasi'] ?? 'menunggu',
      alasanPenolakan: data['alasan_penolakan'],
      idVerifikator: data['id_verifikator'],
      waktuVerifikasi: (data['waktu_verifikasi'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id_pengguna': idPengguna,
      'id_biota': idBiota,
      'jumlah_individu': jumlahIndividu,
      'kondisi': kondisi,
      'catatan': catatan,
      'kisi_lintang': kisiLintang,
      'kisi_bujur': kisiBujur,
      'waktu_pengamatan': Timestamp.fromDate(waktuPengamatan),
      'waktu_lapor': FieldValue.serverTimestamp(),
      'status_verifikasi': statusVerifikasi,
      'alasan_penolakan': alasanPenolakan,
      'id_verifikator': idVerifikator,
      if (waktuVerifikasi != null)
        'waktu_verifikasi': Timestamp.fromDate(waktuVerifikasi!),
    };
  }

  ReportModel copyWith({
    String? id,
    String? idPengguna,
    String? idBiota,
    int? jumlahIndividu,
    String? kondisi,
    String? catatan,
    int? kisiLintang,
    int? kisiBujur,
    DateTime? waktuPengamatan,
    DateTime? waktuLapor,
    String? statusVerifikasi,
    String? alasanPenolakan,
    String? idVerifikator,
    DateTime? waktuVerifikasi,
  }) {
    return ReportModel(
      id: id ?? this.id,
      idPengguna: idPengguna ?? this.idPengguna,
      idBiota: idBiota ?? this.idBiota,
      jumlahIndividu: jumlahIndividu ?? this.jumlahIndividu,
      kondisi: kondisi ?? this.kondisi,
      catatan: catatan ?? this.catatan,
      kisiLintang: kisiLintang ?? this.kisiLintang,
      kisiBujur: kisiBujur ?? this.kisiBujur,
      waktuPengamatan: waktuPengamatan ?? this.waktuPengamatan,
      waktuLapor: waktuLapor ?? this.waktuLapor,
      statusVerifikasi: statusVerifikasi ?? this.statusVerifikasi,
      alasanPenolakan: alasanPenolakan ?? this.alasanPenolakan,
      idVerifikator: idVerifikator ?? this.idVerifikator,
      waktuVerifikasi: waktuVerifikasi ?? this.waktuVerifikasi,
    );
  }

  String get areaPerkiraan => GridCalculator.getAreaName(kisiLintang, kisiBujur);

  @override
  List<Object?> get props => [id, idPengguna, statusVerifikasi, kisiLintang, kisiBujur];
}

/// Public Report model (SRS Section 3.4 - LaporanPublik)
/// Created by admin batch on report verification (FR-31, FR-41)
/// Strictly does NOT contain id_pengguna, exact coordinates, or id_berkas (BR-12)
class PublicReportModel extends Equatable {
  final String id; // same ID as original LaporanBiota
  final String? idBiota;
  final String? namaLokalBiota;
  final int jumlahIndividu;
  final String kondisi;
  final int kisiLintang;
  final int kisiBujur;
  final DateTime waktuPengamatan;
  final DateTime? waktuVerifikasi;
  final List<String> urlFoto;

  const PublicReportModel({
    required this.id,
    this.idBiota,
    this.namaLokalBiota,
    required this.jumlahIndividu,
    required this.kondisi,
    required this.kisiLintang,
    required this.kisiBujur,
    required this.waktuPengamatan,
    this.waktuVerifikasi,
    this.urlFoto = const [],
  });

  factory PublicReportModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return PublicReportModel(
      id: doc.id,
      idBiota: data['id_biota'],
      namaLokalBiota: data['nama_lokal_biota'],
      jumlahIndividu: data['jumlah_individu'] ?? 1,
      kondisi: data['kondisi'] ?? 'sehat',
      kisiLintang: data['kisi_lintang'] ?? 0,
      kisiBujur: data['kisi_bujur'] ?? 0,
      waktuPengamatan: (data['waktu_pengamatan'] as Timestamp?)?.toDate() ?? DateTime.now(),
      waktuVerifikasi: (data['waktu_verifikasi'] as Timestamp?)?.toDate(),
      urlFoto: List<String>.from(data['url_foto'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id_biota': idBiota,
      'nama_lokal_biota': namaLokalBiota,
      'jumlah_individu': jumlahIndividu,
      'kondisi': kondisi,
      'kisi_lintang': kisiLintang,
      'kisi_bujur': kisiBujur,
      'waktu_pengamatan': Timestamp.fromDate(waktuPengamatan),
      'waktu_verifikasi': waktuVerifikasi != null
          ? Timestamp.fromDate(waktuVerifikasi!)
          : FieldValue.serverTimestamp(),
      'url_foto': urlFoto,
    };
  }

  String get areaPerkiraan => GridCalculator.getAreaName(kisiLintang, kisiBujur);

  @override
  List<Object?> get props => [id, idBiota, kisiLintang, kisiBujur];
}

/// Exact Location model (SRS Section 3.4 - LokasiTepat)
/// Kept in a separate document for privacy (NFR-14)
class ExactLocationModel extends Equatable {
  final String idLaporan;
  final double latitude;
  final double longitude;

  const ExactLocationModel({
    required this.idLaporan,
    required this.latitude,
    required this.longitude,
  });

  factory ExactLocationModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return ExactLocationModel(
      idLaporan: doc.id,
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  @override
  List<Object?> get props => [idLaporan, latitude, longitude];
}

/// Report Photo model (SRS Section 3.4 - FotoLaporan)
class ReportPhotoModel extends Equatable {
  final String id;
  final String idLaporan;
  final String urlFoto;
  final String idBerkas; // Cloudinary public_id
  final int urutan;

  const ReportPhotoModel({
    required this.id,
    required this.idLaporan,
    required this.urlFoto,
    required this.idBerkas,
    required this.urutan,
  });

  factory ReportPhotoModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return ReportPhotoModel(
      id: doc.id,
      idLaporan: data['id_laporan'] ?? '',
      urlFoto: data['url_foto'] ?? '',
      idBerkas: data['id_berkas'] ?? '',
      urutan: data['urutan'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id_laporan': idLaporan,
      'url_foto': urlFoto,
      'id_berkas': idBerkas,
      'urutan': urutan,
    };
  }

  @override
  List<Object?> get props => [id, idLaporan, urlFoto, idBerkas];
}

/// Daily Quota entity model (SRS Section 3.4 - KuotaHarian)
/// ID format: {id_pengguna}_{tanggal WIB}
class DailyQuotaModel extends Equatable {
  final String id;
  final String idPengguna;
  final String tanggal; // WIB date string (YYYY-MM-DD)
  final int jumlah;

  const DailyQuotaModel({
    required this.id,
    required this.idPengguna,
    required this.tanggal,
    required this.jumlah,
  });

  factory DailyQuotaModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return DailyQuotaModel(
      id: doc.id,
      idPengguna: data['id_pengguna'] ?? '',
      tanggal: data['tanggal'] ?? '',
      jumlah: data['jumlah'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id_pengguna': idPengguna,
      'tanggal': tanggal,
      'jumlah': jumlah,
    };
  }

  @override
  List<Object?> get props => [id, idPengguna, tanggal, jumlah];
}
