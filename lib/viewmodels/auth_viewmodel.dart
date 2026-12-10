import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/data/repositories/auth_repository.dart';
import 'package:seaward/viewmodels/admin_viewmodel.dart';
import 'package:seaward/viewmodels/catalog_viewmodel.dart';
import 'package:seaward/viewmodels/home_viewmodel.dart';
import 'package:seaward/viewmodels/points_admin_viewmodel.dart';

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
  final void Function()? _onLogoutCleanup;

  AuthViewModel(
    this._authRepository, {
    void Function()? onLogoutCleanup,
  })  : _onLogoutCleanup = onLogoutCleanup,
        super(const AuthState());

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
    if (state.isLoading || state.isGoogleLoading) return;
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
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        userModel: user,
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;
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
    if (state.isLoading || state.isGoogleLoading) return;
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
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        userModel: user,
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: _extractErrorMessage(e),
      );
    }
  }

  Future<void> loginWithGoogle({
    String background = 'umum',
  }) async {
    if (state.isLoading || state.isGoogleLoading) return;
    state = state.copyWith(
      isGoogleLoading: true,
      errorMessage: null,
      isSuccess: false,
    );
    try {
      final user = await _authRepository.loginWithGoogle(
        background: background,
      );
      if (!mounted) return;
      state = state.copyWith(
        isGoogleLoading: false,
        userModel: user,
        isSuccess: true,
      );
    } on AuthCancelledException {
      if (!mounted) return;
      state = state.copyWith(
        isGoogleLoading: false,
        errorMessage: null,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isGoogleLoading: false,
        errorMessage: _extractErrorMessage(e),
      );
    }
  }

  /// Menautkan akun Google dari halaman Profil (`linkWithCredential` + sync MySQL).
  Future<({UserModel? user, String? error, bool cancelled})> linkGoogleAccount() async {
    if (state.isGoogleLoading) {
      return (user: null, error: null, cancelled: true);
    }
    state = state.copyWith(
      isGoogleLoading: true,
      errorMessage: null,
      isSuccess: false,
    );
    try {
      final updatedUser = await _authRepository.linkGoogleAccount();
      if (!mounted) {
        return (user: updatedUser, error: null, cancelled: false);
      }
      state = state.copyWith(
        isGoogleLoading: false,
        userModel: updatedUser,
      );
      return (user: updatedUser, error: null, cancelled: false);
    } on AuthCancelledException {
      if (mounted) {
        state = state.copyWith(isGoogleLoading: false);
      }
      return (user: null, error: null, cancelled: true);
    } catch (e) {
      final msg = _extractErrorMessage(e);
      if (mounted) {
        state = state.copyWith(isGoogleLoading: false);
      }
      return (user: null, error: msg, cancelled: false);
    }
  }

  Future<void> resetPassword(String email) async {
    if (state.isLoading) return;
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      isSuccess: false,
    );
    try {
      await _authRepository.sendPasswordResetEmail(email);
      if (!mounted) return;
      state = state.copyWith(isLoading: false, isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: _extractErrorMessage(e),
      );
    }
  }

  Future<void> logout() async {
    await _authRepository.logout();
    _onLogoutCleanup?.call();
    if (mounted) {
      state = const AuthState();
    }
  }
}

final authViewModelProvider =
    StateNotifierProvider<AuthViewModel, AuthState>((ref) {
  return AuthViewModel(
    ref.watch(authRepositoryProvider),
    onLogoutCleanup: () {
      ref.invalidate(currentUserProfileProvider);
      ref.invalidate(homeViewModelProvider);
      ref.invalidate(catalogViewModelProvider);
      ref.invalidate(allUsersStreamProvider);
      ref.invalidate(userPointSummaryProvider);
      ref.invalidate(adminStatsProvider);
    },
  );
});
