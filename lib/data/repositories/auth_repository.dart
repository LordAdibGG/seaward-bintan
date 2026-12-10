import 'package:firebase_auth/firebase_auth.dart';
import 'package:seaward/core/services/local_database_service.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/data/services/auth_service.dart';
import 'package:seaward/data/services/firestore_service.dart';

abstract class IAuthRepository {
  Stream<User?> get authStateChanges;
  User? get currentUser;
  List<String> get currentLinkedProviders;

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String background = 'umum',
    required bool agreedToPrivacyPolicy,
  });

  Future<UserModel> login({
    required String email,
    required String password,
  });

  Future<UserModel> loginWithGoogle({
    String background = 'umum',
  });

  Future<UserModel> linkGoogleAccount();

  Future<void> sendPasswordResetEmail(String email);
  Future<void> logout();
  Future<UserModel?> getCurrentUserProfile();
  Future<void> updateProfile({
    required String name,
    String? phone,
    required String background,
  });
  Future<void> deleteAccount({required String password});
}

class AuthRepository implements IAuthRepository {
  final IAuthService _authService;
  final IFirestoreService _firestoreService;
  final LocalDatabaseService _localDb;

  AuthRepository({
    IAuthService? authService,
    IFirestoreService? firestoreService,
    LocalDatabaseService? localDb,
  })  : _authService = authService ?? AuthService(),
        _firestoreService = firestoreService ?? FirestoreService(),
        _localDb = localDb ?? LocalDatabaseService.instance;

  @override
  Stream<User?> get authStateChanges => _authService.authStateChanges;

  @override
  User? get currentUser => _authService.currentUser;

  @override
  List<String> get currentLinkedProviders => _authService.currentLinkedProviders;

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String background = 'umum',
    required bool agreedToPrivacyPolicy,
  }) async {
    return await _authService.registerWithEmail(
      name: name,
      email: email,
      password: password,
      phone: phone,
      background: background,
      agreedToPrivacyPolicy: agreedToPrivacyPolicy,
    );
  }

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    return await _authService.loginWithEmail(
      email: email,
      password: password,
    );
  }

  @override
  Future<UserModel> loginWithGoogle({
    String background = 'umum',
  }) async {
    return await _authService.signInWithGoogle(background: background);
  }

  @override
  Future<UserModel> linkGoogleAccount() async {
    return await _authService.linkWithGoogle();
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _authService.sendPasswordResetEmail(email);
  }

  @override
  Future<void> logout() async {
    await _localDb.clearUserData();
    await _authService.logout();
  }

  @override
  Future<UserModel?> getCurrentUserProfile() async {
    return await _authService.getCurrentUserProfile();
  }

  @override
  Future<void> updateProfile({
    required String name,
    String? phone,
    required String background,
  }) async {
    await _authService.updateProfile(
      name: name,
      phone: phone,
      background: background,
    );
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    final user = currentUser;
    if (user == null) return;

    // 1. Re-autentikasi wajib terlebih dahulu (gagal cepat bila sandi/konfirmasi salah)
    await _authService.deleteAccount(password: password);

    // 2. Anonimkan PII akun pada MySQL backend selagi token Firebase masih aktif
    await _authService.anonymizeAccountOnBackend();

    // 3. Anonimkan & bersihkan seluruh koleksi Firestore (termasuk ProgresKuis & LencanaKuis)
    await _firestoreService.anonymizeAndCleanUserData(user.uid);

    // 4. Hapus seluruh data lokal SQLite & foto draf di disk
    await _localDb.clearUserData();

    // 5. Hapus akun Firebase Auth & bersihkan sesi GoogleSignIn
    await user.delete();
    await _authService.logout();
  }
}
