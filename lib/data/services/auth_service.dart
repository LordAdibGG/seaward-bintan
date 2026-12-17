import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/data/services/api_client_service.dart';

abstract class IAuthService {
  Stream<User?> get authStateChanges;
  User? get currentUser;
  List<String> get currentLinkedProviders;

  Future<UserModel> registerWithEmail({
    required String name,
    required String email,
    required String password,
    String? phone,
    String background = 'umum',
    required bool agreedToPrivacyPolicy,
  });

  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
  });

  Future<UserModel> signInWithGoogle({
    String background = 'umum',
  });

  Future<UserModel> linkWithGoogle();

  Future<UserModel> syncUserToMysql({
    String? nama,
    String? nomorTelepon,
    String? latarBelakang,
  });

  Future<void> sendPasswordResetEmail(String email);
  Future<void> logout();
  Future<UserModel?> getCurrentUserProfile();
  Future<void> updateProfile({
    required String name,
    String? phone,
    required String background,
  });
  Future<void> deleteAccount({required String password});
  Future<void> anonymizeAccountOnBackend();
}

class AuthService implements IAuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;
  final ApiClientService _apiClient;

  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
    ApiClientService? apiClient,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _googleSignIn = googleSignIn ??
            GoogleSignIn(
              scopes: const <String>['email', 'profile'],
              serverClientId: kIsWeb
                  ? null
                  : '979557266340-ftnm23h2hoqo10r6a40ace24n60bicf9.apps.googleusercontent.com',
            ),
        _apiClient = apiClient ?? ApiClientService();

  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  @override
  User? get currentUser => _auth.currentUser;

  @override
  List<String> get currentLinkedProviders {
    final user = _auth.currentUser;
    if (user == null) return const [];
    return user.providerData
        .map((info) => info.providerId)
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
  }

  /// Sinkronisasi ke `POST /api/auth/sync` pada Backend Node.js + MySQL Laragon.
  /// Otomatis membuat baris di tabel `users` MySQL jika belum ada (`role='user'`, `points=0`)
  /// dan mengembalikan profil + role terbaru dari MySQL.
  @override
  Future<UserModel> syncUserToMysql({
    String? nama,
    String? nomorTelepon,
    String? latarBelakang,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Sesi autentikasi tidak ditemukan.');
    }

    final providers = currentLinkedProviders;
    final response = await _apiClient.post(
      '/auth/sync',
      body: {
        if (nama != null && nama.trim().isNotEmpty) 'nama': nama.trim(),
        if (nomorTelepon != null) 'nomorTelepon': nomorTelepon.trim(),
        if (latarBelakang != null && latarBelakang.isNotEmpty)
          'latarBelakang': latarBelakang,
        if (providers.isNotEmpty) 'linkedProviders': providers,
      },
    );

    final data = response['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const ApiException(
        'Data pengguna dari server MySQL kosong.',
        code: 'EMPTY_SYNC_DATA',
      );
    }

    final mysqlUser = UserModel.fromMysqlJson(data);
    final mergedProviders = <String>{
      ...mysqlUser.authProviders,
      ...providers,
    }.toList();

    return mysqlUser.copyWith(
      authProviders: mergedProviders.isEmpty ? const ['password'] : mergedProviders,
    );
  }

  /// Menjaga dokumen minimal di Firestore `/Pengguna/{uid}` tetap tersedia
  /// agar fitur konservasi SeaWard (pelaporan biota & kuis) tetap berjalan mulus tanpa error.
  Future<void> _ensureConservationDocExists(
    User user, {
    String? name,
    String? phone,
    String background = 'umum',
  }) async {
    try {
      final docRef =
          _firestore.collection(AppConstants.usersCollection).doc(user.uid);
      final snap = await docRef.get();
      if (!snap.exists) {
        final fallbackModel = UserModel(
          id: user.uid,
          nama: (name ?? user.displayName ?? user.email?.split('@').first ?? 'Pengguna')
              .trim(),
          email: (user.email ?? '').trim(),
          foto: user.photoURL,
          nomorTelepon: phone?.trim(),
          latarBelakang: background,
          peran: 'pengguna',
          statusAkun: 'aktif',
          waktuDaftar: DateTime.now(),
          waktuPersetujuan: DateTime.now(),
        );
        await docRef.set(fallbackModel.toFirestore());
      }
    } catch (_) {
      // Non-blocking: sumber kebenaran utama user, role, & poin ada di MySQL Laragon
    }
  }

  /// Memuat profil fallback langsung dari Firebase Auth + Cloud Firestore
  /// ketika backend MySQL lokal tidak terjangkau (mis. user membuka aplikasi
  /// dari jaringan WiFi berbeda atau paket data seluler).
  Future<UserModel> _loadFallbackProfileFromFirebase(
    User user, {
    String? name,
    String? phone,
    String background = 'umum',
  }) async {
    final providers = currentLinkedProviders;
    bool hasAdminClaim = false;
    try {
      final tokenResult = await user.getIdTokenResult();
      hasAdminClaim = tokenResult.claims?['admin'] == true;
    } catch (_) {}

    try {
      final fsDoc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .get();
      if (fsDoc.exists) {
        final fsUser = UserModel.fromFirestore(fsDoc);
        return fsUser.copyWith(
          peran: hasAdminClaim ? 'admin' : fsUser.peran,
          authProviders:
              providers.isEmpty ? const ['password'] : providers,
        );
      }
    } catch (_) {}

    return UserModel(
      id: user.uid,
      mysqlId: null,
      nama: (name ?? user.displayName ?? user.email?.split('@').first ?? 'Pengguna')
          .trim(),
      email: (user.email ?? '').trim(),
      foto: user.photoURL,
      nomorTelepon: phone?.trim(),
      latarBelakang: background,
      peran: hasAdminClaim ? 'admin' : 'pengguna',
      statusAkun: 'aktif',
      points: 0,
      authProviders: providers.isEmpty ? const ['password'] : providers,
      waktuDaftar: DateTime.now(),
    );
  }

  /// Sinkronisasi ke MySQL apabila terjangkau; jika server lokal offline /
  /// beda WiFi (`API_UNREACHABLE`), tetap lanjut mulus lewat Firebase Cloud.
  Future<UserModel> _syncUserWithFirebaseFallback(
    User user, {
    String? nama,
    String? nomorTelepon,
    String latarBelakang = 'umum',
  }) async {
    _apiClient.resetReachabilityCache();
    try {
      return await syncUserToMysql(
        nama: nama,
        nomorTelepon: nomorTelepon,
        latarBelakang: latarBelakang,
      );
    } on ApiException catch (e) {
      if (e.code == 'API_UNREACHABLE') {
        return _loadFallbackProfileFromFirebase(
          user,
          name: nama,
          phone: nomorTelepon,
          background: latarBelakang,
        );
      }
      rethrow;
    } on SocketException {
      return _loadFallbackProfileFromFirebase(
        user,
        name: nama,
        phone: nomorTelepon,
        background: latarBelakang,
      );
    }
  }

  @override
  Future<UserModel> registerWithEmail({
    required String name,
    required String email,
    required String password,
    String? phone,
    String background = 'umum',
    required bool agreedToPrivacyPolicy,
  }) async {
    if (!agreedToPrivacyPolicy) {
      throw const ValidationException(
        'Pendaftaran ditolak: Anda wajib menyetujui kebijakan privasi sebelum membuat akun.',
      );
    }

    User? createdUser;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw const AuthException('Gagal membuat akun autentikasi.');
      }
      createdUser = user;

      await user.updateDisplayName(name.trim());

      await _ensureConservationDocExists(
        user,
        name: name.trim(),
        phone: phone,
        background: background,
      );

      // Sinkronkan ke MySQL bila terjangkau; jika beda jaringan/offline, tetap sukses via Firebase Cloud
      final syncedUser = await _syncUserWithFirebaseFallback(
        user,
        nama: name.trim(),
        nomorTelepon: phone,
        latarBelakang: background,
      );

      return syncedUser;
    } on FirebaseAuthException catch (e) {
      throw _handleFirebaseAuthException(e);
    } on AppException {
      if (createdUser != null) {
        try {
          await _firestore
              .collection(AppConstants.usersCollection)
              .doc(createdUser.uid)
              .delete();
        } catch (_) {}
        try {
          await createdUser.delete();
        } catch (_) {}
      }
      await _safeSignOutAll();
      rethrow;
    } on SocketException {
      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (_) {}
      }
      await _safeSignOutAll();
      throw const AuthException(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
        code: 'network-error',
      );
    } catch (e) {
      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (_) {}
      }
      await _safeSignOutAll();
      throw AuthException('Gagal melakukan pendaftaran: $e');
    }
  }

  @override
  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw const AuthException('Sesi pengguna tidak ditemukan.');
      }

      await _ensureConservationDocExists(user);

      // Sinkronkan ke MySQL bila terjangkau; jika beda jaringan/offline, fallback ke Firebase Cloud
      final syncedUser = await _syncUserWithFirebaseFallback(user);

      if (!syncedUser.isActive) {
        await _safeSignOutAll();
        throw const DeactivatedAccountException();
      }

      return syncedUser;
    } on FirebaseAuthException catch (e) {
      throw _handleFirebaseAuthException(e);
    } on AppException {
      await _safeSignOutAll();
      rethrow;
    } on SocketException {
      await _safeSignOutAll();
      throw const AuthException(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
        code: 'network-error',
      );
    } catch (e) {
      await _safeSignOutAll();
      throw AuthException('Gagal login: $e');
    }
  }

  /// Login atau Daftar menggunakan Akun Google (`GoogleAuthProvider` + `POST /api/auth/sync`).
  @override
  Future<UserModel> signInWithGoogle({
    String background = 'umum',
  }) async {
    try {
      UserCredential userCredential;

      if (kIsWeb) {
        final googleProvider = GoogleAuthProvider();
        googleProvider.addScope('email');
        googleProvider.addScope('profile');
        googleProvider.setCustomParameters({'prompt': 'select_account'});
        userCredential = await _auth.signInWithPopup(googleProvider);
      } else {
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
        if (googleUser == null) {
          throw const AuthCancelledException(
            'Login dengan Google dibatalkan.',
          );
        }

        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;

        if (googleAuth.idToken == null && googleAuth.accessToken == null) {
          throw const AuthException(
            'Gagal memperoleh token dari Google. Pastikan SHA-1 & SHA-256 sudah didaftarkan di Firebase Console.',
            code: 'missing-google-token',
          );
        }

        final OAuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        userCredential = await _auth.signInWithCredential(credential);
      }

      final user = userCredential.user;
      if (user == null) {
        throw const AuthException('Gagal mendapatkan sesi akun Google.');
      }

      await _ensureConservationDocExists(
        user,
        name: user.displayName,
        background: background,
      );

      // Sinkronkan ke MySQL bila terjangkau; jika beda jaringan/offline, fallback ke Firebase Cloud
      final syncedUser = await _syncUserWithFirebaseFallback(
        user,
        nama: user.displayName,
        latarBelakang: background,
      );

      if (!syncedUser.isActive) {
        await _safeSignOutAll();
        throw const DeactivatedAccountException();
      }

      return syncedUser;
    } on AuthCancelledException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      await _safeSignOutGoogleOnly();
      throw _handleFirebaseAuthException(e);
    } on PlatformException catch (e) {
      await _safeSignOutGoogleOnly();
      if (e.code == 'sign_in_canceled' || e.code == 'canceled') {
        throw const AuthCancelledException('Login dengan Google dibatalkan.');
      }
      if (e.code == 'network_error') {
        throw const AuthException(
          'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
          code: 'network-error',
        );
      }
      throw AuthException(
        'Gagal masuk dengan Google (${e.code}). Pastikan SHA-1 & SHA-256 sudah ditambahkan di Firebase Console dan file google-services.json sudah diperbarui.',
        code: e.code,
      );
    } on AppException {
      await _safeSignOutAll();
      rethrow;
    } on SocketException {
      await _safeSignOutAll();
      throw const AuthException(
        'Tidak ada koneksi internet atau server API tidak terjangkau.',
        code: 'network-error',
      );
    } catch (e) {
      await _safeSignOutAll();
      throw AuthException('Gagal masuk dengan Google: $e');
    }
  }

  /// Menautkan (Bind / Link) akun Google ke user yang sedang login dengan Email/Password.
  @override
  Future<UserModel> linkWithGoogle() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Anda harus masuk terlebih dahulu.');
    }

    if (currentLinkedProviders.contains('google.com')) {
      throw const AuthException(
        'Akun Anda sudah tertaut dengan Google.',
        code: 'provider-already-linked',
      );
    }

    try {
      if (kIsWeb) {
        final googleProvider = GoogleAuthProvider();
        googleProvider.setCustomParameters({'prompt': 'select_account'});
        await user.linkWithPopup(googleProvider);
      } else {
        // Putus sesi cache pemilih akun Google agar user bebas memilih akun Google yang ingin ditautkan
        await _safeSignOutGoogleOnly();
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
        if (googleUser == null) {
          throw const AuthCancelledException(
            'Penautan akun Google dibatalkan.',
          );
        }

        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;

        final OAuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        await user.linkWithCredential(credential);
      }

      await user.reload();
      await _auth.currentUser?.getIdToken(true);

      // Sinkronkan daftar provider terbaru ('password,google.com') & foto ke MySQL bila terjangkau
      return await _syncUserWithFirebaseFallback(user);
    } on AuthCancelledException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      await _safeSignOutGoogleOnly();
      throw _handleFirebaseAuthException(e);
    } on PlatformException catch (e) {
      await _safeSignOutGoogleOnly();
      if (e.code == 'sign_in_canceled' || e.code == 'canceled') {
        throw const AuthCancelledException('Penautan akun Google dibatalkan.');
      }
      if (e.code == 'network_error') {
        throw const AuthException(
          'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
          code: 'network-error',
        );
      }
      throw AuthException(
        'Gagal menautkan akun Google (${e.code}). Pastikan SHA-1 & SHA-256 sudah terdaftar di Firebase Console.',
        code: e.code,
      );
    } on AppException {
      rethrow;
    } catch (e) {
      throw AuthException('Gagal menautkan akun Google: $e');
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _handleFirebaseAuthException(e);
    }
  }

  @override
  Future<void> logout() async {
    await _safeSignOutAll();
  }

  Future<void> _safeSignOutGoogleOnly() async {
    if (!kIsWeb) {
      try {
        await _googleSignIn.signOut();
      } catch (_) {}
    }
  }

  Future<void> _safeSignOutAll() async {
    if (!kIsWeb) {
      try {
        await _googleSignIn.signOut();
      } catch (_) {}
    }
    try {
      await _auth.signOut();
    } catch (_) {}
  }

  @override
  Future<UserModel?> getCurrentUserProfile() async {
    final user = currentUser;
    if (user == null) return null;

    try {
      final response = await _apiClient.get('/profile');
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) return null;

      final mysqlUser = UserModel.fromMysqlJson(data);
      final mergedProviders = <String>{
        ...mysqlUser.authProviders,
        ...currentLinkedProviders,
      }.toList();

      return mysqlUser.copyWith(
        authProviders: mergedProviders.isEmpty ? const ['password'] : mergedProviders,
      );
    } on ApiException catch (e) {
      if (e.code == 'USER_NOT_SYNCED') {
        // Sesi lama yang belum terdaftar di tabel `users` MySQL -> sinkronkan otomatis
        return await syncUserToMysql(nama: user.displayName);
      }
      if (e.code == 'API_UNREACHABLE') {
        return _loadFallbackProfileFromFirebase(user);
      }
      rethrow;
    }
  }

  @override
  Future<void> updateProfile({
    required String name,
    String? phone,
    required String background,
  }) async {
    final user = currentUser;
    if (user == null) throw const AuthException('Pengguna belum login.');

    await user.updateDisplayName(name.trim());

    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(user.uid)
        .set(
      {
        'nama': name.trim(),
        'nomor_telepon': phone?.trim(),
        'latar_belakang': background,
      },
      SetOptions(merge: true),
    );

    try {
      await _apiClient.put(
        '/profile',
        body: {
          'nama': name.trim(),
          'nomorTelepon': phone?.trim(),
          'latarBelakang': background,
        },
      );
    } on ApiException catch (e) {
      if (e.code != 'API_UNREACHABLE') rethrow;
    } on SocketException {
      // Tetap sukses via Firebase Cloud saat server lokal tidak terjangkau
    }
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    final user = currentUser;
    if (user == null) throw const AuthException('Pengguna belum login.');

    final email = user.email;
    if (email == null) throw const AuthException('Email tidak valid.');

    if (currentLinkedProviders.contains('password')) {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );

      try {
        await user.reauthenticateWithCredential(credential);
      } on FirebaseAuthException catch (e) {
        throw _handleFirebaseAuthException(e);
      }
    } else if (currentLinkedProviders.contains('google.com')) {
      try {
        if (kIsWeb) {
          await user.reauthenticateWithPopup(GoogleAuthProvider());
        } else {
          final googleUser = await _googleSignIn.signIn();
          if (googleUser == null) {
            throw const AuthCancelledException('Konfirmasi Google dibatalkan.');
          }
          final googleAuth = await googleUser.authentication;
          final cred = GoogleAuthProvider.credential(
            accessToken: googleAuth.accessToken,
            idToken: googleAuth.idToken,
          );
          await user.reauthenticateWithCredential(cred);
        }
      } on FirebaseAuthException catch (e) {
        throw _handleFirebaseAuthException(e);
      }
    }
  }

  @override
  Future<void> anonymizeAccountOnBackend() async {
    try {
      await _apiClient.delete('/profile');
    } on ApiException catch (e) {
      // Jika baris user belum ada di MySQL atau server lokal tidak terjangkau, lanjutkan penghapusan Firebase
      if (e.code == 'USER_NOT_SYNCED' || e.code == 'API_UNREACHABLE') return;
      rethrow;
    } on SocketException {
      return;
    }
  }

  AppException _handleFirebaseAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return const AuthException(
          'Akun dengan email ini tidak ditemukan.',
          code: 'user-not-found',
        );
      case 'wrong-password':
      case 'invalid-credential':
        return const AuthException(
          'Email atau kata sandi salah. Silakan periksa kembali.',
          code: 'wrong-password',
        );
      case 'email-already-in-use':
        return const AuthException(
          'Email ini sudah terdaftar. Silakan masuk atau gunakan email lain.',
          code: 'email-already-in-use',
        );
      case 'account-exists-with-different-credential':
        return const AuthException(
          'Email ini sudah terdaftar menggunakan metode masuk lain (misal Email & Kata Sandi). '
          'Silakan masuk dengan metode tersebut terlebih dahulu, lalu tautkan akun Google melalui menu Profil.',
          code: 'account-exists-with-different-credential',
        );
      case 'credential-already-in-use':
        return const AuthException(
          'Akun Google ini sudah tertaut dengan pengguna SeaWard yang lain. Silakan pilih akun Google berbeda.',
          code: 'credential-already-in-use',
        );
      case 'provider-already-linked':
        return const AuthException(
          'Akun Anda sudah tertaut dengan Google.',
          code: 'provider-already-linked',
        );
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
        return const AuthCancelledException(
          'Jendela login Google ditutup sebelum selesai.',
        );
      case 'network-request-failed':
        return const AuthException(
          'Koneksi internet terputus. Periksa jaringan Anda lalu coba lagi.',
          code: 'network-request-failed',
        );
      case 'invalid-email':
        return const AuthException(
          'Format alamat email tidak valid.',
          code: 'invalid-email',
        );
      case 'weak-password':
        return const AuthException(
          'Kata sandi terlalu lemah. Gunakan minimal 8 karakter.',
          code: 'weak-password',
        );
      case 'user-disabled':
        return const DeactivatedAccountException();
      case 'requires-recent-login':
        return const AuthException(
          'Demi keamanan, silakan keluar (Logout) lalu masuk kembali sebelum melakukan tindakan ini.',
          code: 'requires-recent-login',
        );
      case 'too-many-requests':
        return const AuthException(
          'Terlalu banyak percobaan. Silakan tunggu beberapa saat lagi.',
          code: 'too-many-requests',
        );
      default:
        return AuthException(
          e.message ?? 'Terjadi kesalahan autentikasi (${e.code}).',
          code: e.code,
        );
    }
  }
}
