import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:flutter_movie_app/core/error/exceptions.dart';
import 'package:flutter_movie_app/core/error/failures.dart';
import 'package:flutter_movie_app/core/network/network_info.dart';
import 'package:flutter_movie_app/features/movies/data/datasources/movie_local_datasource.dart';
import 'package:flutter_movie_app/features/movies/data/datasources/movie_remote_datasource.dart';
import 'package:flutter_movie_app/features/movies/data/models/movie_model.dart';
import 'package:flutter_movie_app/features/movies/data/repositories/movie_repository_impl.dart';

// --- Mocks (mocktail) ---
class MockRemoteDataSource extends Mock implements MovieRemoteDataSource {}

class MockLocalDataSource extends Mock implements MovieLocalDataSource {}

class MockNetworkInfo extends Mock implements NetworkInfo {}

void main() {
  late MovieRepositoryImpl repository;
  late MockRemoteDataSource mockRemote;
  late MockLocalDataSource mockLocal;
  late MockNetworkInfo mockNetworkInfo;

  const tMovie = MovieModel(
    hiveId: 1,
    hiveTitle: 'Inception',
    hiveOverview: 'Un voleur qui s\'infiltre dans les rêves.',
    hiveVoteAverage: 8.8,
    hivePosterPath: '/poster.jpg',
    hiveReleaseDate: '2010-07-16',
  );
  final tMovieList = [tMovie];

  setUp(() {
    mockRemote = MockRemoteDataSource();
    mockLocal = MockLocalDataSource();
    mockNetworkInfo = MockNetworkInfo();
    // Note : ces tests mockent directement MovieLocalDataSource, donc le
    // détail movieBox/metaBox de MovieLocalDataSourceImpl n'a pas d'impact
    // ici. Voir movie_local_datasource_test.dart pour un test dédié à
    // l'implémentation Hive elle-même si besoin.
    repository = MovieRepositoryImpl(
      remoteDataSource: mockRemote,
      localDataSource: mockLocal,
      networkInfo: mockNetworkInfo,
    );
  });

  group('getPopularMovies', () {
    // --- Test 1 : succès API + mise en cache ---------------------------
    test(
      'doit retourner les données distantes et les mettre en cache '
      'quand le device est en ligne et l\'appel API réussit',
      () async {
        // Arrange
        when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => true);
        when(() => mockRemote.getPopularMovies(page: any(named: 'page')))
            .thenAnswer((_) async => tMovieList);
        when(() => mockLocal.cachePopularMovies(any())).thenAnswer((_) async {});

        // Act
        final result = await repository.getPopularMovies();

        // Assert
        expect(result, Right<Failure, List<MovieModel>>(tMovieList));
        verify(() => mockRemote.getPopularMovies(page: 1)).called(1);
        // Vérifie explicitement que la mise en cache a bien été déclenchée.
        verify(() => mockLocal.cachePopularMovies(tMovieList)).called(1);
        verifyNever(() => mockLocal.getCachedPopularMovies());
      },
    );

    // --- Test 2 : bascule automatique sur le cache (offline) -----------
    test(
      'doit retourner les données du cache local quand le device est '
      'hors-ligne, sans jamais appeler l\'API',
      () async {
        // Arrange
        when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => false);
        when(() => mockLocal.getCachedPopularMovies())
            .thenAnswer((_) async => tMovieList);

        // Act
        final result = await repository.getPopularMovies();

        // Assert
        expect(result, Right<Failure, List<MovieModel>>(tMovieList));
        verify(() => mockLocal.getCachedPopularMovies()).called(1);
        verifyNever(() => mockRemote.getPopularMovies(page: any(named: 'page')));
      },
    );

    // --- Test 2 bis : bascule sur le cache après un échec réseau en cours d'appel
    test(
      'doit basculer sur le cache si le réseau est annoncé disponible mais '
      'que l\'appel API échoue avec une NetworkException',
      () async {
        when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => true);
        when(() => mockRemote.getPopularMovies(page: any(named: 'page')))
            .thenThrow(const NetworkException());
        when(() => mockLocal.getCachedPopularMovies())
            .thenAnswer((_) async => tMovieList);

        final result = await repository.getPopularMovies();

        expect(result, Right<Failure, List<MovieModel>>(tMovieList));
        verify(() => mockLocal.getCachedPopularMovies()).called(1);
      },
    );

    // --- Test 3 : échec total -> exception explicite --------------------
    test(
      'doit retourner un NoDataFailure quand ni l\'API ni le cache '
      'ne fournissent de données',
      () async {
        // Arrange : pas de réseau ET cache vide.
        when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => false);
        when(() => mockLocal.getCachedPopularMovies())
            .thenThrow(const CacheException());

        // Act
        final result = await repository.getPopularMovies();

        // Assert
        expect(result, const Left<Failure, List<MovieModel>>(NoDataFailure()));
        result.fold(
          (failure) => expect(failure, isA<NoDataFailure>()),
          (_) => fail('Le résultat aurait dû être un Left(NoDataFailure)'),
        );
      },
    );

    // --- Test complémentaire : erreur serveur -> pas de fallback cache --
    test(
      'doit propager un ServerFailure sans tenter le cache en cas '
      'd\'erreur serveur (ex: 500), car ce n\'est pas un problème réseau',
      () async {
        when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => true);
        when(() => mockRemote.getPopularMovies(page: any(named: 'page')))
            .thenThrow(const ServerException(statusCode: 500));

        final result = await repository.getPopularMovies();

        expect(result.isLeft(), true);
        result.fold(
          (failure) => expect(failure, isA<ServerFailure>()),
          (_) => fail('Le résultat aurait dû être un Left(ServerFailure)'),
        );
        verifyNever(() => mockLocal.getCachedPopularMovies());
      },
    );
  });
}
