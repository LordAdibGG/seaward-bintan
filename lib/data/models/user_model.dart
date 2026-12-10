import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// User entity model yang mendukung penuh sinkronisasi MySQL Laragon REST API
/// sekaligus menjaga kompatibilitas mundur dengan fitur konservasi SeaWard.
class UserModel extends Equatable {
  final String id; // firebase_uid
  final int? mysqlId; // users.id di MySQL Laragon
  final String nama;
  final String email;
  final String? foto;
  final String? nomorTelepon;
  final String latarBelakang; // nelayan, pelaku_wisata, pelajar, umum
  final String peran; // 'pengguna' atau 'admin'
  final String statusAkun; // 'aktif' atau 'nonaktif'
  final int points; // Saldo poin real-time dari kolom `users.points` MySQL
  final List<String> authProviders; // contoh: ['password'], ['google.com'], ['password', 'google.com']
  final String? tokenFcm;
  final DateTime waktuDaftar;
  final DateTime? waktuPersetujuan;

  const UserModel({
    required this.id,
    this.mysqlId,
    required this.nama,
    required this.email,
    this.foto,
    this.nomorTelepon,
    this.latarBelakang = 'umum',
    this.peran = 'pengguna',
    this.statusAkun = 'aktif',
    this.points = 0,
    this.authProviders = const ['password'],
    this.tokenFcm,
    required this.waktuDaftar,
    this.waktuPersetujuan,
  });

  /// Mapping dari response JSON REST API Node.js + MySQL Laragon (`/api/auth/sync` & `/api/profile`)
  factory UserModel.fromMysqlJson(Map<String, dynamic> json) {
    final rawRole = (json['role'] ?? 'user').toString().toLowerCase();
    final mappedPeran = rawRole == 'admin' ? 'admin' : 'pengguna';

    final rawProviders = json['authProviders'];
    List<String> parsedProviders = const ['password'];
    if (rawProviders is List) {
      final items = rawProviders
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (items.isNotEmpty) {
        parsedProviders = items;
      }
    }

    DateTime parsedCreated = DateTime.now();
    if (json['createdAt'] != null) {
      parsedCreated =
          DateTime.tryParse(json['createdAt'].toString())?.toLocal() ??
              DateTime.now();
    }

    return UserModel(
      id: (json['firebaseUid'] ?? json['id'] ?? '').toString(),
      mysqlId: json['id'] is num ? (json['id'] as num).toInt() : int.tryParse('${json['id']}'),
      nama: (json['nama'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      foto: json['foto']?.toString(),
      nomorTelepon: json['nomorTelepon']?.toString(),
      latarBelakang: (json['latarBelakang'] ?? 'umum').toString(),
      peran: mappedPeran,
      statusAkun: (json['statusAkun'] ?? 'aktif').toString(),
      points: json['points'] is num
          ? (json['points'] as num).toInt()
          : (int.tryParse('${json['points']}') ?? 0),
      authProviders: parsedProviders,
      waktuDaftar: parsedCreated,
      waktuPersetujuan: parsedCreated,
    );
  }

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return UserModel(
      id: doc.id,
      nama: data['nama'] ?? '',
      email: data['email'] ?? '',
      foto: data['foto'],
      nomorTelepon: data['nomor_telepon'],
      latarBelakang: data['latar_belakang'] ?? 'umum',
      peran: data['peran'] ?? 'pengguna',
      statusAkun: data['status_akun'] ?? 'aktif',
      tokenFcm: data['token_fcm'],
      waktuDaftar:
          (data['waktu_daftar'] as Timestamp?)?.toDate() ?? DateTime.now(),
      waktuPersetujuan: (data['waktu_persetujuan'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'nama': nama,
      'email': email,
      if (foto != null) 'foto': foto,
      'nomor_telepon': nomorTelepon,
      'latar_belakang': latarBelakang,
      'peran': peran,
      'status_akun': statusAkun,
      'token_fcm': tokenFcm,
      'waktu_daftar': Timestamp.fromDate(waktuDaftar),
      if (waktuPersetujuan != null)
        'waktu_persetujuan': Timestamp.fromDate(waktuPersetujuan!),
    };
  }

  UserModel copyWith({
    String? id,
    int? mysqlId,
    String? nama,
    String? email,
    String? foto,
    String? nomorTelepon,
    String? latarBelakang,
    String? peran,
    String? statusAkun,
    int? points,
    List<String>? authProviders,
    String? tokenFcm,
    DateTime? waktuDaftar,
    DateTime? waktuPersetujuan,
  }) {
    return UserModel(
      id: id ?? this.id,
      mysqlId: mysqlId ?? this.mysqlId,
      nama: nama ?? this.nama,
      email: email ?? this.email,
      foto: foto ?? this.foto,
      nomorTelepon: nomorTelepon ?? this.nomorTelepon,
      latarBelakang: latarBelakang ?? this.latarBelakang,
      peran: peran ?? this.peran,
      statusAkun: statusAkun ?? this.statusAkun,
      points: points ?? this.points,
      authProviders: authProviders ?? this.authProviders,
      tokenFcm: tokenFcm ?? this.tokenFcm,
      waktuDaftar: waktuDaftar ?? this.waktuDaftar,
      waktuPersetujuan: waktuPersetujuan ?? this.waktuPersetujuan,
    );
  }

  bool get isAdmin => peran == 'admin';
  bool get isActive => statusAkun == 'aktif';
  bool get hasGoogleLinked => authProviders.contains('google.com');
  bool get hasPasswordLinked => authProviders.contains('password');

  @override
  List<Object?> get props => [
        id,
        mysqlId,
        nama,
        email,
        foto,
        peran,
        statusAkun,
        points,
        authProviders,
        waktuPersetujuan,
      ];
}
