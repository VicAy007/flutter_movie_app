import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../constants/api_constants.dart';
import '../network/dio_client.dart';
import '../network/network_info.dart';

import '../../features/movies/data/datasources/movie_local_datasource.dart';
import '../../features/movies/data/datasources/movie_remote_datasource.dart';
import '../../features/movies/data/models/movie_model.dart';
import '../../features/movies/data/repositories/movie_repository_impl.dart';
import '../../features/movies/domain/repositories/movie_repository.dart';
import '../../features/movies/domain/usecases/get_movie_details.dart';
import '../../features/movies/domain/usecases/get_popular_movies.dart';

import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/models/user_model.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/domain/usecases/logout_usecase.dart';
import '../../features/auth/domain/usecases/register_usecase.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

/// Ce fichier centralise l'assemblage (composition root) de toutes les
/// dépendances de l'application via Riverpod. C'est le SEUL endroit où les
/// implémentations concrètes (Data) sont reliées aux abstractions (Domain).

// --- Infrastructure bas niveau -------------------------------------------

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

final connectivityProvider = Provider<Connectivity>((ref) => Connectivity());

final networkInfoProvider = Provider<NetworkInfo>((ref) {
  return NetworkInfoImpl(ref.watch(connectivityProvider));
});

/// Client Dio principal, avec l'AuthInterceptor branché. `onAuthFailure`
/// invalide simplement l'état d'auth en mémoire ; la redirection effective
/// vers /login est gérée par le routeur qui écoute [authStateProvider].
final dioClientProvider = Provider<DioClient>((ref) {
  return DioClient(
    secureStorage: ref.watch(secureStorageProvider),
    baseUrl: ApiConstants.tmdbBaseUrl,
    onAuthFailure: () async {
      ref.read(authStateProvider.notifier).forceLogout();
    },
  );
});

final supabaseClientProvider = Provider<supabase.SupabaseClient>((ref) {
  return supabase.Supabase.instance.client;
});

// --- Boxes Hive (doivent être ouvertes dans main() avant runApp) --------

final movieBoxProvider = Provider<Box<MovieModel>>((ref) {
  return Hive.box<MovieModel>(HiveBoxes.movies);
});

final movieMetaBoxProvider = Provider<Box>((ref) {
  return Hive.box(HiveBoxes.moviesMeta);
});

final userBoxProvider = Provider<Box<UserModel>>((ref) {
  return Hive.box<UserModel>(HiveBoxes.userSession);
});

// --- Feature: movies -------------------------------------------------------

final movieRemoteDataSourceProvider = Provider<MovieRemoteDataSource>((ref) {
  return MovieRemoteDataSourceImpl(ref.watch(dioClientProvider).dio);
});

final movieLocalDataSourceProvider = Provider<MovieLocalDataSource>((ref) {
  return MovieLocalDataSourceImpl(
    movieBox: ref.watch(movieBoxProvider),
    metaBox: ref.watch(movieMetaBoxProvider),
  );
});

final movieRepositoryProvider = Provider<MovieRepository>((ref) {
  return MovieRepositoryImpl(
    remoteDataSource: ref.watch(movieRemoteDataSourceProvider),
    localDataSource: ref.watch(movieLocalDataSourceProvider),
    networkInfo: ref.watch(networkInfoProvider),
  );
});

final getPopularMoviesProvider = Provider((ref) {
  return GetPopularMovies(ref.watch(movieRepositoryProvider));
});

final getMovieDetailsProvider = Provider((ref) {
  return GetMovieDetails(ref.watch(movieRepositoryProvider));
});

// --- Feature: auth -----------------------------------------------------

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSourceImpl(ref.watch(supabaseClientProvider));
});

final authLocalDataSourceProvider = Provider<AuthLocalDataSource>((ref) {
  return AuthLocalDataSourceImpl(
    userBox: ref.watch(userBoxProvider),
    secureStorage: ref.watch(secureStorageProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    remoteDataSource: ref.watch(authRemoteDataSourceProvider),
    localDataSource: ref.watch(authLocalDataSourceProvider),
  );
});

final loginUseCaseProvider = Provider((ref) => LoginUseCase(ref.watch(authRepositoryProvider)));
final registerUseCaseProvider =
    Provider((ref) => RegisterUseCase(ref.watch(authRepositoryProvider)));
final logoutUseCaseProvider = Provider((ref) => LogoutUseCase(ref.watch(authRepositoryProvider)));

// authStateProvider est défini dans features/auth/presentation/providers/auth_provider.dart
// (référencé ici pour le callback onAuthFailure ci-dessus).
