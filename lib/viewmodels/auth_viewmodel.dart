import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/data/repositories/auth_repository.dart';

class AuthState {
  final bool isLoading;
  final bool isGoogleLoading;
  final UserModel? userModel;
  final String? errorMessage;
  final bool isSuccess;

  const AuthState({
    this.isLoading = false,
    this.isGoogleLoading = false,
    this.userModel,
    this.errorMessage,
    this.isSuccess = false,
  });

  bool get isAnyLoading => isLoading || isGoogleLoading;

  AuthState copyWith({
    bool? isLoading,
    bool? isGoogleLoading,
    UserModel? userModel,
    String? errorMessage,
    bool? isSuccess,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isGoogleLoading: isGoogleLoading ?? this.isGoogleLoading,
      userModel: userModel ?? this.userModel,
      errorMessage: errorMessage,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

class AuthViewModel extends StateNotifier<AuthState> {
  final IAuthRepository _authRepository;

  AuthViewModel(this._authRepository) : super(const AuthState());

  String _extractErrorMessage(Object e) {
    if (e is AppException) {
      return e.message;
    }
    return e
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('AppException: ', '');
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      isSuccess: false,
    );
    try {
      final user = await _authRepository.login(
        email: email,
        password: password,
      );
      state = state.copyWith(
        isLoading: false,
        userModel: user,
        isSuccess: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _extractErrorMessage(e),
      );
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String background = 'umum',
    required bool agreedToPrivacy,
  }) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      isSuccess: false,
    );
    try {
      final user = await _authRepository.register(
        name: name,
        email: email,
        password: password,
        phone: phone,
        background: background,
        agreedToPrivacyPolicy: agreedToPrivacy,
      );
      state = state.copyWith(
        isLoading: false,
        userModel: user,
        isSuccess: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _extractErrorMessage(e),
      );
    }
  }

  Future<void> loginWithGoogle({
    String background = 'umum',
  }) async {
    state = state.copyWith(
      isGoogleLoading: true,
      errorMessage: null,
      isSuccess: false,
    );
    try {
      final user = await _authRepository.loginWithGoogle(
        background: background,
      );
      state = state.copyWith(
        isGoogleLoading: false,
        userModel: user,
        isSuccess: true,
      );
    } on AuthCancelledException {
      // User sengaja menutup dialog pemilih akun Google -> hentikan loading dengan bersih
      state = state.copyWith(
        isGoogleLoading: false,
        errorMessage: null,
      );
    } catch (e) {
      state = state.copyWith(
        isGoogleLoading: false,
        errorMessage: _extractErrorMessage(e),
      );
    }
  }

  /// Menautkan akun Google dari halaman Profil (`linkWithCredential` + sync MySQL).
  /// Mengembalikan `(UserModel?, String? error)` agar halaman Profil dapat menampilkan SnackBar yang presisi.
  Future<({UserModel? user, String? error, bool cancelled})> linkGoogleAccount() async {
    state = state.copyWith(isGoogleLoading: true, errorMessage: null);
    try {
      final updatedUser = await _authRepository.linkGoogleAccount();
      state = state.copyWith(
        isGoogleLoading: false,
        userModel: updatedUser,
      );
      return (user: updatedUser, error: null, cancelled: false);
    } on AuthCancelledException {
      state = state.copyWith(isGoogleLoading: false);
      return (user: null, error: null, cancelled: true);
    } catch (e) {
      final msg = _extractErrorMessage(e);
      state = state.copyWith(isGoogleLoading: false);
      return (user: null, error: msg, cancelled: false);
    }
  }

  Future<void> resetPassword(String email) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _authRepository.sendPasswordResetEmail(email);
      state = state.copyWith(isLoading: false, isSuccess: true);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _extractErrorMessage(e),
      );
    }
  }

  Future<void> logout() async {
    await _authRepository.logout();
    state = const AuthState();
  }
}

final authViewModelProvider =
    StateNotifierProvider<AuthViewModel, AuthState>((ref) {
  return AuthViewModel(ref.watch(authRepositoryProvider));
});
