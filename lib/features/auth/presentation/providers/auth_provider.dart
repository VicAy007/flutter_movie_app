import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../domain/entities/user_entity.dart';

/// État d'authentification exposé à toute l'application. Le routeur
/// (GoRouter ou équivalent) écoute ce provider pour rediriger automatiquement
/// vers /login ou /home selon la valeur de [AuthState.user].
class AuthState {
  final UserEntity? user;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({this.user, this.isLoading = false, this.errorMessage});

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    UserEntity? user,
    bool? isLoading,
    String? errorMessage,
    bool clearUser = false,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthStateNotifier extends StateNotifier<AuthState> {
  final Ref ref;
  AuthStateNotifier(this.ref) : super(const AuthState()) {
    _restoreSession();
  }

  /// Au démarrage de l'app, tente de restaurer une session déjà persistée
  /// localement (permet de rester connecté hors-ligne entre deux lancements).
  Future<void> _restoreSession() async {
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.getCurrentUser();
    result.fold(
      (failure) => state = state.copyWith(errorMessage: failure.message),
      (user) => state = state.copyWith(user: user),
    );
  }

  Future<void> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final useCase = ref.read(loginUseCaseProvider);
    final result = await useCase(email: email, password: password);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (user) => state = state.copyWith(isLoading: false, user: user, clearError: true),
    );
  }

  Future<void> register({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final useCase = ref.read(registerUseCaseProvider);
    final result = await useCase(email: email, password: password);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (user) => state = state.copyWith(isLoading: false, user: user, clearError: true),
    );
  }

  Future<void> logout() async {
    final useCase = ref.read(logoutUseCaseProvider);
    await useCase();
    state = state.copyWith(clearUser: true);
  }

  /// Déclenché par l'AuthInterceptor Dio quand le refresh token échoue.
  /// Purge l'état en mémoire pour forcer la redirection vers le login,
  /// sans attendre un nouvel appel réseau de logout (déjà invalide).
  void forceLogout() {
    state = state.copyWith(clearUser: true, errorMessage: 'Session expirée, veuillez vous reconnecter.');
  }
}

final authStateProvider = StateNotifierProvider<AuthStateNotifier, AuthState>((ref) {
  return AuthStateNotifier(ref);
});
