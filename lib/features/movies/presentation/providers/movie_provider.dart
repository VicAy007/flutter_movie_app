import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/movie_entity.dart';

/// État de l'écran "films populaires". [isFromCache] permet à l'UI
/// d'afficher un bandeau "Mode hors-ligne — données en cache" quand les
/// données ne proviennent pas d'un appel réseau frais.
class MoviesState {
  final List<MovieEntity> movies;
  final bool isLoading;
  final String? errorMessage;
  final bool isFromCache;

  const MoviesState({
    this.movies = const [],
    this.isLoading = false,
    this.errorMessage,
    this.isFromCache = false,
  });

  MoviesState copyWith({
    List<MovieEntity>? movies,
    bool? isLoading,
    String? errorMessage,
    bool? isFromCache,
    bool clearError = false,
  }) {
    return MoviesState(
      movies: movies ?? this.movies,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isFromCache: isFromCache ?? this.isFromCache,
    );
  }
}

class MoviesNotifier extends StateNotifier<MoviesState> {
  final Ref ref;
  MoviesNotifier(this.ref) : super(const MoviesState()) {
    loadPopularMovies();
  }

  Future<void> loadPopularMovies({int page = 1}) async {
    state = state.copyWith(isLoading: true, clearError: true);

    final isConnected = await ref.read(networkInfoProvider).isConnected;
    final useCase = ref.read(getPopularMoviesProvider);
    final result = await useCase(page: page);

    result.fold(
      (failure) {
        // Message utilisateur explicite selon le type d'échec, conformément
        // à l'exigence de "gestion d'erreurs réseau avec messages utilisateur".
        final message = switch (failure) {
          NoDataFailure() =>
            "Aucune connexion et aucune donnée hors-ligne disponible pour l'instant.",
          NetworkFailure() => "Pas de connexion internet. Vérifiez votre réseau.",
          UnauthorizedFailure() => "Votre session a expiré. Veuillez vous reconnecter.",
          _ => failure.message,
        };
        state = state.copyWith(isLoading: false, errorMessage: message);
      },
      (movies) => state = state.copyWith(
        isLoading: false,
        movies: movies,
        isFromCache: !isConnected,
        clearError: true,
      ),
    );
  }
}

final moviesProvider = StateNotifierProvider<MoviesNotifier, MoviesState>((ref) {
  return MoviesNotifier(ref);
});
