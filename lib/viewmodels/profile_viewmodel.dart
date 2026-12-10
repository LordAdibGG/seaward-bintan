import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/data/repositories/auth_repository.dart';

class ProfileState {
  final bool isLoading;
  final UserModel? userModel;
  final String? errorMessage;
  final bool isSuccess;
  final bool isAccountDeleted;

  const ProfileState({
    this.isLoading = false,
    this.userModel,
    this.errorMessage,
    this.isSuccess = false,
    this.isAccountDeleted = false,
  });

  ProfileState copyWith({
    bool? isLoading,
    UserModel? userModel,
    String? errorMessage,
    bool? isSuccess,
    bool? isAccountDeleted,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      userModel: userModel ?? this.userModel,
      errorMessage: errorMessage,
      isSuccess: isSuccess ?? this.isSuccess,
      isAccountDeleted: isAccountDeleted ?? this.isAccountDeleted,
    );
  }
}

class ProfileViewModel extends StateNotifier<ProfileState> {
  final IAuthRepository _authRepository;

  ProfileViewModel(this._authRepository) : super(const ProfileState()) {
    loadProfile();
  }

  Future<void> loadProfile() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final user = await _authRepository.getCurrentUserProfile();
      if (!mounted) return;
      state = state.copyWith(isLoading: false, userModel: user);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> updateProfile({
    required String name,
    String? phone,
    required String background,
  }) async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      await _authRepository.updateProfile(
        name: name,
        phone: phone,
        background: background,
      );
      final updated = await _authRepository.getCurrentUserProfile();
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        userModel: updated,
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> deleteAccount({required String password}) async {
    if (state.isLoading) return;
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      isAccountDeleted: false,
    );
    try {
      await _authRepository.deleteAccount(password: password);
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        isAccountDeleted: true,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }
}

final profileViewModelProvider =
    StateNotifierProvider.autoDispose<ProfileViewModel, ProfileState>((ref) {
  return ProfileViewModel(ref.watch(authRepositoryProvider));
});
