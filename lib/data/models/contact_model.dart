import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// Contact institution model (SRS Section 3.4 - KontakInstansi, FR-37)
class ContactModel extends Equatable {
  final String id;
  final String namaInstansi;
  final String nomorTelepon;
  final String keterangan;

  const ContactModel({
    required this.id,
    required this.namaInstansi,
    required this.nomorTelepon,
    required this.keterangan,
  });

  factory ContactModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return ContactModel(
      id: doc.id,
      namaInstansi: data['nama_instansi'] ?? '',
      nomorTelepon: data['nomor_telepon'] ?? '',
      keterangan: data['keterangan'] ?? '',
    );
  }

  factory ContactModel.fromJson(Map<String, dynamic> json) {
    return ContactModel(
      id: json['id'] ?? '',
      namaInstansi: json['nama_instansi'] ?? '',
      nomorTelepon: json['nomor_telepon'] ?? '',
      keterangan: json['keterangan'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'nama_instansi': namaInstansi,
      'nomor_telepon': nomorTelepon,
      'keterangan': keterangan,
    };
  }

  @override
  List<Object?> get props => [id, namaInstansi, nomorTelepon];
}
