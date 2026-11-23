import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../data/auth_repository.dart';
import '../domain/auth_user.dart';

class AuthState {
  final AuthUser? user;
  final bool isLoading;
  final bool isInitialized;
  final String? error;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.isInitialized = false,
    this.error,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AuthUser? user,
    bool clearUser = false,
    bool? isLoading,
    bool? isInitialized,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      isInitialized: isInitialized ?? this.isInitialized,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  final AuthRepository _authRepository;
  final TokenStorage _tokenStorage;

  AuthController(this._authRepository, this._tokenStorage)
      : super(const AuthState()) {
    restoreSession();
  }

  Future<void> restoreSession() async {
    try {
      final token = await _tokenStorage.getToken();
      if (token == null || token.isEmpty) {
        state = state.copyWith(isInitialized: true, clearUser: true);
        return;
      }

      final user = await _authRepository.fetchMe();
      state = state.copyWith(user: user, isInitialized: true, clearError: true);
    } catch (_) {
      await _tokenStorage.deleteToken();
      state = state.copyWith(isInitialized: true, clearUser: true);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _authRepository.login(
        email: email.trim(),
        password: password,
      );
      await _tokenStorage.saveToken(result.token);
      state = state.copyWith(
        user: result.user,
        isLoading: false,
        isInitialized: true,
        clearError: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: extractApiErrorMessage(e),
      );
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String username,
    required String password,
    String? position,
    int? heightCm,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _authRepository.register(
        email: email.trim(),
        username: username.trim(),
        password: password,
        position: position,
        heightCm: heightCm,
      );
      await _tokenStorage.saveToken(result.token);
      state = state.copyWith(
        user: result.user,
        isLoading: false,
        isInitialized: true,
        clearError: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: extractApiErrorMessage(e),
      );
      return false;
    }
  }

  Future<void> logout() async {
    await _tokenStorage.deleteToken();
    state = state.copyWith(clearUser: true, clearError: true);
  }

  Future<void> deleteAccount() async {
    await _authRepository.deleteMyAccount();
    await _tokenStorage.deleteToken();
    state = state.copyWith(clearUser: true, clearError: true);
  }

  void updateUser(AuthUser updatedUser) {
    state = state.copyWith(user: updatedUser, clearError: true);
  }

  void clearError() {
    if (state.error != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  final storage = ref.watch(tokenStorageProvider);
  return AuthController(repo, storage);
});
