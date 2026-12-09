import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// Biota entity model (SRS Section 3.4 - Biota)
class BiotaModel extends Equatable {
  final String id;
  final String idKelompok;
  final String namaLokal;
  final String namaIlmiah;
  final String ciriCiri;
  final String habitat;
  final String penyebaran;
  final String ancaman;
  final String statusIucn;
  final String statusPerlindungan;
  final String urlFoto;
  final String sumberRujukan;
  final String statusPublikasi; // 'draf' or 'terbit'
  final DateTime? waktuDiubah;
  final bool dihapus;

  const BiotaModel({
    required this.id,
    required this.idKelompok,
    required this.namaLokal,
    required this.namaIlmiah,
    required this.ciriCiri,
    required this.habitat,
    required this.penyebaran,
    required this.ancaman,
    required this.statusIucn,
    required this.statusPerlindungan,
    required this.urlFoto,
    required this.sumberRujukan,
    this.statusPublikasi = 'draf',
    this.waktuDiubah,
    this.dihapus = false,
  });

  factory BiotaModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return BiotaModel(
      id: doc.id,
      idKelompok: data['id_kelompok'] ?? '',
      namaLokal: data['nama_lokal'] ?? '',
      namaIlmiah: data['nama_ilmiah'] ?? '',
      ciriCiri: data['ciri_ciri'] ?? '',
      habitat: data['habitat'] ?? '',
      penyebaran: data['penyebaran'] ?? '',
      ancaman: data['ancaman'] ?? '',
      statusIucn: data['status_iucn'] ?? 'NE',
      statusPerlindungan: data['status_perlindungan'] ?? 'tidak_dilindungi',
      urlFoto: data['url_foto'] ?? '',
      sumberRujukan: data['sumber_rujukan'] ?? '',
      statusPublikasi: data['status_publikasi'] ?? 'draf',
      waktuDiubah: (data['waktu_diubah'] as Timestamp?)?.toDate(),
      dihapus: data['dihapus'] ?? false,
    );
  }

  factory BiotaModel.fromSqlite(Map<String, dynamic> map) {
    return BiotaModel(
      id: map['id'] as String,
      idKelompok: map['id_kelompok'] as String? ?? '',
      namaLokal: map['nama_lokal'] as String? ?? '',
      namaIlmiah: map['nama_ilmiah'] as String? ?? '',
      ciriCiri: map['ciri_ciri'] as String? ?? '',
      habitat: map['habitat'] as String? ?? '',
      penyebaran: map['penyebaran'] as String? ?? '',
      ancaman: map['ancaman'] as String? ?? '',
      statusIucn: map['status_iucn'] as String? ?? 'NE',
      statusPerlindungan: map['status_perlindungan'] as String? ?? 'tidak_dilindungi',
      urlFoto: map['url_foto'] as String? ?? '',
      sumberRujukan: map['sumber_rujukan'] as String? ?? '',
      statusPublikasi: map['status_publikasi'] as String? ?? 'terbit',
      waktuDiubah: map['waktu_diubah'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['waktu_diubah'] as int)
          : null,
      dihapus: (map['dihapus'] as int?) == 1,
    );
  }

  factory BiotaModel.fromJson(Map<String, dynamic> json) {
    return BiotaModel(
      id: json['id'] ?? '',
      idKelompok: json['id_kelompok'] ?? '',
      namaLokal: json['nama_lokal'] ?? '',
      namaIlmiah: json['nama_ilmiah'] ?? '',
      ciriCiri: json['ciri_ciri'] ?? '',
      habitat: json['habitat'] ?? '',
      penyebaran: json['penyebaran'] ?? '',
      ancaman: json['ancaman'] ?? '',
      statusIucn: json['status_iucn'] ?? 'NE',
      statusPerlindungan: json['status_perlindungan'] ?? 'tidak_dilindungi',
      urlFoto: json['url_foto'] ?? '',
      sumberRujukan: json['sumber_rujukan'] ?? '',
      statusPublikasi: json['status_publikasi'] ?? 'terbit',
      waktuDiubah: DateTime.now(),
      dihapus: false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id_kelompok': idKelompok,
      'nama_lokal': namaLokal,
      'nama_ilmiah': namaIlmiah,
      'ciri_ciri': ciriCiri,
      'habitat': habitat,
      'penyebaran': penyebaran,
      'ancaman': ancaman,
      'status_iucn': statusIucn,
      'status_perlindungan': statusPerlindungan,
      'url_foto': urlFoto,
      'sumber_rujukan': sumberRujukan,
      'status_publikasi': statusPublikasi,
      'waktu_diubah': FieldValue.serverTimestamp(),
      'dihapus': dihapus,
    };
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'id_kelompok': idKelompok,
      'nama_lokal': namaLokal,
      'nama_ilmiah': namaIlmiah,
      'ciri_ciri': ciriCiri,
      'habitat': habitat,
      'penyebaran': penyebaran,
      'ancaman': ancaman,
      'status_iucn': statusIucn,
      'status_perlindungan': statusPerlindungan,
      'url_foto': urlFoto,
      'sumber_rujukan': sumberRujukan,
      'status_publikasi': statusPublikasi,
      'waktu_diubah': waktuDiubah?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch,
      'dihapus': dihapus ? 1 : 0,
    };
  }

  BiotaModel copyWith({
    String? id,
    String? idKelompok,
    String? namaLokal,
    String? namaIlmiah,
    String? ciriCiri,
    String? habitat,
    String? penyebaran,
    String? ancaman,
    String? statusIucn,
    String? statusPerlindungan,
    String? urlFoto,
    String? sumberRujukan,
    String? statusPublikasi,
    DateTime? waktuDiubah,
    bool? dihapus,
  }) {
    return BiotaModel(
      id: id ?? this.id,
      idKelompok: idKelompok ?? this.idKelompok,
      namaLokal: namaLokal ?? this.namaLokal,
      namaIlmiah: namaIlmiah ?? this.namaIlmiah,
      ciriCiri: ciriCiri ?? this.ciriCiri,
      habitat: habitat ?? this.habitat,
      penyebaran: penyebaran ?? this.penyebaran,
      ancaman: ancaman ?? this.ancaman,
      statusIucn: statusIucn ?? this.statusIucn,
      statusPerlindungan: statusPerlindungan ?? this.statusPerlindungan,
      urlFoto: urlFoto ?? this.urlFoto,
      sumberRujukan: sumberRujukan ?? this.sumberRujukan,
      statusPublikasi: statusPublikasi ?? this.statusPublikasi,
      waktuDiubah: waktuDiubah ?? this.waktuDiubah,
      dihapus: dihapus ?? this.dihapus,
    );
  }

  @override
  List<Object?> get props => [id, namaLokal, namaIlmiah, statusPublikasi, dihapus];
}

/// Biota Group model (SRS Section 3.4 - KelompokBiota)
class BiotaGroupModel extends Equatable {
  final String id;
  final String namaKelompok;

  const BiotaGroupModel({
    required this.id,
    required this.namaKelompok,
  });

  factory BiotaGroupModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return BiotaGroupModel(
      id: doc.id,
      namaKelompok: data['nama_kelompok'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'nama_kelompok': namaKelompok,
    };
  }

  @override
  List<Object?> get props => [id, namaKelompok];
}
