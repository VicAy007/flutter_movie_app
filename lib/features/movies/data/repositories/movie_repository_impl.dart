import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/movie_entity.dart';
import '../../domain/repositories/movie_repository.dart';
import '../datasources/movie_local_datasource.dart';
import '../datasources/movie_remote_datasource.dart';

/// Implémentation concrète du contrat [MovieRepository].
///
/// C'est ICI que vit la logique "offline-first" demandée par le cahier des
/// charges :
///   1. On vérifie l'état du réseau via [NetworkInfo].
///   2. Si connecté : on tente l'appel API.
///        - succès -> on met à jour le cache Hive puis on retourne les
///          données fraîches.
///        - échec réseau (NetworkException) pendant l'appel -> on retombe
///          sur le cache.
///        - échec serveur/auth (ServerException/UnauthorizedException) ->
///          on NE tente PAS le cache : c'est une vraie erreur métier, pas
///          un problème de connectivité, donc on la propage telle quelle.
///   3. Si non connecté dès le départ : on va direct au cache.
///   4. Si le cache est également vide (CacheException) -> on lève
///      [NoDataFailure], l'exception "de synthèse" explicite attendue par
///      la couche Presentation.
class MovieRepositoryImpl implements MovieRepository {
  final MovieRemoteDataSource remoteDataSource;
  final MovieLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  const MovieRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<Either<Failure, List<MovieEntity>>> getPopularMovies({int page = 1}) async {
    final isConnected = await networkInfo.isConnected;

    if (isConnected) {
      try {
        final remoteMovies = await remoteDataSource.getPopularMovies(page: page);
        // Étape clé du mode hors-ligne : on met systématiquement à jour le
        // cache local à chaque succès réseau, pour que la prochaine
        // consultation hors-ligne dispose des données les plus récentes.
        await localDataSource.cachePopularMovies(remoteMovies);
        return Right(remoteMovies);
      } on NetworkException {
        // Le réseau était annoncé disponible mais l'appel a échoué quand
        // même (ex: coupure pendant la requête) -> fallback cache.
        return _getFromCacheOrFail();
      } on UnauthorizedException catch (e) {
        return Left(UnauthorizedFailure(e.message));
      } on ServerException catch (e) {
        return Left(ServerFailure(e.message));
      }
    }

    // Pas de réseau dès le départ -> on va directement au cache.
    return _getFromCacheOrFail();
  }

  Future<Either<Failure, List<MovieEntity>>> _getFromCacheOrFail() async {
    try {
      final cachedMovies = await localDataSource.getCachedPopularMovies();
      return Right(cachedMovies);
    } on CacheException {
      // Ni l'API ni le cache n'ont pu fournir de données : exception
      // explicite remontée à l'UI (cf. cahier des charges).
      return const Left(NoDataFailure());
    }
  }

  @override
  Future<Either<Failure, MovieEntity>> getMovieDetails(int movieId) async {
    final isConnected = await networkInfo.isConnected;

    if (isConnected) {
      try {
        final movie = await remoteDataSource.getMovieDetails(movieId);
        await localDataSource.cacheMovieDetails(movie);
        return Right(movie);
      } on NetworkException {
        return _getDetailsFromCacheOrFail(movieId);
      } on UnauthorizedException catch (e) {
        return Left(UnauthorizedFailure(e.message));
      } on ServerException catch (e) {
        return Left(ServerFailure(e.message));
      }
    }

    return _getDetailsFromCacheOrFail(movieId);
  }

  Future<Either<Failure, MovieEntity>> _getDetailsFromCacheOrFail(int movieId) async {
    try {
      final cachedMovie = await localDataSource.getCachedMovieDetails(movieId);
      return Right(cachedMovie);
    } on CacheException {
      return const Left(NoDataFailure());
    }
  }

  @override
  Future<Either<Failure, List<MovieEntity>>> searchMovies(String query) async {
    // La recherche n'a pas de fallback cache pertinent (résultat dépendant
    // d'une requête arbitraire) : elle nécessite explicitement le réseau.
    final isConnected = await networkInfo.isConnected;
    if (!isConnected) {
      return const Left(NetworkFailure());
    }
    try {
      final results = await remoteDataSource.searchMovies(query);
      return Right(results);
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    } on UnauthorizedException catch (e) {
      return Left(UnauthorizedFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    }
  }
}
