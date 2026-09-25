import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/movie_entity.dart';

/// Contrat (interface) du Repository, défini côté Domain.
///
/// La couche Domain ne connaît QUE cette abstraction : elle ignore
/// totalement si les données viennent de TMDB, de Hive, ou d'ailleurs.
/// C'est la couche Data qui fournit l'implémentation concrète
/// ([MovieRepositoryImpl]) injectée via un provider Riverpod.
///
/// Chaque méthode retourne un `Either<Failure, T>` :
///  - `Left(Failure)` en cas d'échec (réseau, cache vide, etc.)
///  - `Right(T)` en cas de succès.
/// Ce pattern évite les exceptions non gérées qui remontent jusqu'à l'UI et
/// force l'appelant à traiter explicitement le cas d'erreur.
abstract class MovieRepository {
  /// Récupère la liste des films populaires.
  /// Stratégie : tente l'API -> si succès, met à jour le cache local et
  /// retourne les données fraîches -> si échec réseau, retombe sur le
  /// cache Hive -> si le cache est également vide, retourne un [NoDataFailure].
  Future<Either<Failure, List<MovieEntity>>> getPopularMovies({int page = 1});

  /// Récupère le détail d'un film par son identifiant, avec la même
  /// stratégie de fallback online -> cache.
  Future<Either<Failure, MovieEntity>> getMovieDetails(int movieId);

  /// Recherche de films par mot-clé (nécessite le réseau : pas de fallback
  /// cache pertinent pour une recherche arbitraire).
  Future<Either<Failure, List<MovieEntity>>> searchMovies(String query);
}
