import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// Article entity model (SRS Section 3.4 - Artikel)
class ArticleModel extends Equatable {
  final String id;
  final String? idAdmin;
  final String kategori; // ekosistem, konservasi, panduan
  final String judul;
  final String isi;
  final String? urlGambar;
  final DateTime? waktuTerbit;

  const ArticleModel({
    required this.id,
    this.idAdmin,
    required this.kategori,
    required this.judul,
    required this.isi,
    this.urlGambar,
    this.waktuTerbit,
  });

  factory ArticleModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return ArticleModel(
      id: doc.id,
      idAdmin: data['id_admin'],
      kategori: data['kategori'] ?? 'ekosistem',
      judul: data['judul'] ?? '',
      isi: data['isi'] ?? '',
      urlGambar: data['url_gambar'],
      waktuTerbit: (data['waktu_terbit'] as Timestamp?)?.toDate(),
    );
  }

  factory ArticleModel.fromJson(Map<String, dynamic> json) {
    return ArticleModel(
      id: json['id'] ?? '',
      idAdmin: json['id_admin'],
      kategori: json['kategori'] ?? 'ekosistem',
      judul: json['judul'] ?? '',
      isi: json['isi'] ?? '',
      urlGambar: json['url_gambar'],
      waktuTerbit: DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id_admin': idAdmin,
      'kategori': kategori,
      'judul': judul,
      'isi': isi,
      'url_gambar': urlGambar,
      'waktu_terbit': waktuTerbit != null
          ? Timestamp.fromDate(waktuTerbit!)
          : FieldValue.serverTimestamp(),
    };
  }

  ArticleModel copyWith({
    String? id,
    String? idAdmin,
    String? kategori,
    String? judul,
    String? isi,
    String? urlGambar,
    DateTime? waktuTerbit,
  }) {
    return ArticleModel(
      id: id ?? this.id,
      idAdmin: idAdmin ?? this.idAdmin,
      kategori: kategori ?? this.kategori,
      judul: judul ?? this.judul,
      isi: isi ?? this.isi,
      urlGambar: urlGambar ?? this.urlGambar,
      waktuTerbit: waktuTerbit ?? this.waktuTerbit,
    );
  }

  @override
  List<Object?> get props => [id, judul, kategori];
}
