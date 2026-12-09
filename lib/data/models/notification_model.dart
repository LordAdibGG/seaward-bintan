import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// In-app notification model (SRS FR-17)
class NotificationModel extends Equatable {
  final String id;
  final String idPengguna;
  final String judul;
  final String pesan;
  final String? idLaporan;
  final String tipe; // 'status_laporan', 'info', 'peringatan'
  final bool dibaca;
  final DateTime waktu;

  const NotificationModel({
    required this.id,
    required this.idPengguna,
    required this.judul,
    required this.pesan,
    this.idLaporan,
    this.tipe = 'status_laporan',
    this.dibaca = false,
    required this.waktu,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return NotificationModel(
      id: doc.id,
      idPengguna: data['id_pengguna'] ?? '',
      judul: data['judul'] ?? '',
      pesan: data['pesan'] ?? '',
      idLaporan: data['id_laporan'],
      tipe: data['tipe'] ?? 'status_laporan',
      dibaca: data['dibaca'] ?? false,
      waktu: (data['waktu'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id_pengguna': idPengguna,
      'judul': judul,
      'pesan': pesan,
      'id_laporan': idLaporan,
      'tipe': tipe,
      'dibaca': dibaca,
      'waktu': Timestamp.fromDate(waktu),
    };
  }

  NotificationModel copyWith({bool? dibaca}) {
    return NotificationModel(
      id: id,
      idPengguna: idPengguna,
      judul: judul,
      pesan: pesan,
      idLaporan: idLaporan,
      tipe: tipe,
      dibaca: dibaca ?? this.dibaca,
      waktu: waktu,
    );
  }

  @override
  List<Object?> get props => [id, idPengguna, dibaca, waktu];
}
