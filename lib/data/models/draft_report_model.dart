import 'package:equatable/equatable.dart';
import 'package:seaward/core/utils/grid_calculator.dart';
import 'package:seaward/core/utils/wib_date_utils.dart';

/// Local draft report entity stored in SQLite (SRS FR-13)
/// Supports offline-first reporting, max 20 drafts per device,
/// 30-day expiration check, retry counts.
class DraftReportModel extends Equatable {
  final String id;
  final String? idBiota;
  final String? namaLokalBiota;
  final int jumlahIndividu;
  final String kondisi;
  final String? catatan;
  final double latitude;
  final double longitude;
  final DateTime waktuPengamatan;
  final DateTime waktuSimpan;
  final String status; // 'draf', 'kedaluwarsa', 'sedang_kirim', 'gagal'
  final int retryCount;
  final String? errorMessage;
  final List<DraftPhotoModel> photos;

  const DraftReportModel({
    required this.id,
    this.idBiota,
    this.namaLokalBiota,
    required this.jumlahIndividu,
    required this.kondisi,
    this.catatan,
    required this.latitude,
    required this.longitude,
    required this.waktuPengamatan,
    required this.waktuSimpan,
    this.status = 'draf',
    this.retryCount = 0,
    this.errorMessage,
    this.photos = const [],
  });

  factory DraftReportModel.fromSqlite(Map<String, dynamic> map, {List<DraftPhotoModel>? photos}) {
    return DraftReportModel(
      id: map['id'] as String,
      idBiota: map['id_biota'] as String?,
      namaLokalBiota: map['nama_lokal_biota'] as String?,
      jumlahIndividu: map['jumlah_individu'] as int? ?? 1,
      kondisi: map['kondisi'] as String? ?? 'sehat',
      catatan: map['catatan'] as String?,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      waktuPengamatan: DateTime.fromMillisecondsSinceEpoch(map['waktu_pengamatan'] as int),
      waktuSimpan: DateTime.fromMillisecondsSinceEpoch(map['waktu_simpan'] as int),
      status: map['status'] as String? ?? 'draf',
      retryCount: map['retry_count'] as int? ?? 0,
      errorMessage: map['error_message'] as String?,
      photos: photos ?? [],
    );
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'id_biota': idBiota,
      'nama_lokal_biota': namaLokalBiota,
      'jumlah_individu': jumlahIndividu,
      'kondisi': kondisi,
      'catatan': catatan,
      'latitude': latitude,
      'longitude': longitude,
      'waktu_pengamatan': waktuPengamatan.millisecondsSinceEpoch,
      'waktu_simpan': waktuSimpan.millisecondsSinceEpoch,
      'status': status,
      'retry_count': retryCount,
      'error_message': errorMessage,
    };
  }

  DraftReportModel copyWith({
    String? status,
    int? retryCount,
    String? errorMessage,
    List<DraftPhotoModel>? photos,
  }) {
    return DraftReportModel(
      id: id,
      idBiota: idBiota,
      namaLokalBiota: namaLokalBiota,
      jumlahIndividu: jumlahIndividu,
      kondisi: kondisi,
      catatan: catatan,
      latitude: latitude,
      longitude: longitude,
      waktuPengamatan: waktuPengamatan,
      waktuSimpan: waktuSimpan,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      errorMessage: errorMessage ?? this.errorMessage,
      photos: photos ?? this.photos,
    );
  }

  /// Check if draft observation time is older than 30 days (FR-13d)
  bool get isExpired => WibDateUtils.isOlderThan30Days(waktuPengamatan);

  int get kisiLintang => GridCalculator.calculateKisiLintang(latitude);
  int get kisiBujur => GridCalculator.calculateKisiBujur(longitude);
  String get areaPerkiraan => GridCalculator.getAreaName(kisiLintang, kisiBujur);

  @override
  List<Object?> get props => [id, status, retryCount, photos];
}

/// Local draft photo model stored in SQLite
class DraftPhotoModel extends Equatable {
  final String id;
  final String idDraft;
  final String localPath;
  final int urutan;

  const DraftPhotoModel({
    required this.id,
    required this.idDraft,
    required this.localPath,
    required this.urutan,
  });

  factory DraftPhotoModel.fromSqlite(Map<String, dynamic> map) {
    return DraftPhotoModel(
      id: map['id'] as String,
      idDraft: map['id_draft'] as String,
      localPath: map['local_path'] as String,
      urutan: map['urutan'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'id_draft': idDraft,
      'local_path': localPath,
      'urutan': urutan,
    };
  }

  @override
  List<Object?> get props => [id, idDraft, localPath, urutan];
}
