import 'package:hive/hive.dart';

import '../../../../core/error/exceptions.dart';
import '../models/movie_model.dart';

/// Datasource local : lit/écrit dans la box Hive `movies_box`. Ne connaît
/// rien du réseau ni de TMDB — pure persistance clé/valeur.
abstract class MovieLocalDataSource {
  /// Retourne les films populaires en cache. Lève [CacheException] si la
  /// box est vide (aucune donnée n'a jamais été mise en cache).
  Future<List<MovieModel>> getCachedPopularMovies();

  /// Sauvegarde la liste des films populaires (écrase le cache précédent).
  Future<void> cachePopularMovies(List<MovieModel> movies);

  /// Retourne le détail d'un film en cache, ou lève [CacheException].
  Future<MovieModel> getCachedMovieDetails(int movieId);

  Future<void> cacheMovieDetails(MovieModel movie);
}

class MovieLocalDataSourceImpl implements MovieLocalDataSource {
  final Box<MovieModel> movieBox;
  // Box distincte et NON typée : `movieBox` est un Box<MovieModel> et ne
  // peut donc contenir que des MovieModel. La liste des ids (List<int>)
  // doit vivre dans une box séparée pour éviter l'erreur de typage Hive.
  final Box metaBox;

  const MovieLocalDataSourceImpl({required this.movieBox, required this.metaBox});

  static const _popularMoviesIdsKey = 'popular_movies_ids';

  @override
  Future<List<MovieModel>> getCachedPopularMovies() async {
    // On stocke la liste des films populaires comme une liste d'identifiants
    // (`popular_movies_ids`), chaque film étant ensuite indexé individuellement
    // sous la clé `movie_{id}`. Cela permet de réutiliser le même cache
    // unitaire entre la liste et l'écran de détail, sans duplication.
    final rawIds = metaBox.get(_popularMoviesIdsKey);
    final ids = (rawIds as List?)?.cast<int>();
    if (ids == null || ids.isEmpty) {
      throw const CacheException('Aucun film populaire en cache.');
    }
    final movies = ids
        .map((id) => movieBox.get('movie_$id'))
        .whereType<MovieModel>() // ignore les entrées éventuellement absentes
        .toList();
    if (movies.isEmpty) {
      throw const CacheException('Aucun film populaire en cache.');
    }
    return movies;
  }

  @override
  Future<void> cachePopularMovies(List<MovieModel> movies) async {
    final ids = <int>[];
    for (final movie in movies) {
      await movieBox.put('movie_${movie.id}', movie);
      ids.add(movie.id);
    }
    await metaBox.put(_popularMoviesIdsKey, ids);
  }

  @override
  Future<MovieModel> getCachedMovieDetails(int movieId) async {
    final cached = movieBox.get('movie_$movieId');
    if (cached == null) {
      throw CacheException('Aucun détail en cache pour le film $movieId.');
    }
    return cached;
  }

  @override
  Future<void> cacheMovieDetails(MovieModel movie) async {
    await movieBox.put('movie_${movie.id}', movie);
  }
}
