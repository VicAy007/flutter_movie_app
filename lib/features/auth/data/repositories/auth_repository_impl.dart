import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';

/// Pour l'authentification, la stratégie diffère volontairement de celle des
/// `movies` : login/register EXIGENT le réseau (on ne peut pas "s'authentifier
/// hors-ligne" auprès d'un serveur qu'on ne peut pas joindre). En revanche,
/// [getCurrentUser] lit la session déjà persistée localement, ce qui permet
/// à un utilisateur déjà connecté de rester connecté même hors-ligne.
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  const AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  }) async {
    try {
      final user = await remoteDataSource.login(email: email, password: password);
      await localDataSource.cacheUserSession(user);
      return Right(user);
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> register({
    required String email,
    required String password,
  }) async {
    try {
      final user = await remoteDataSource.register(email: email, password: password);
      await localDataSource.cacheUserSession(user);
      return Right(user);
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    // Toujours purger le stockage local, même si l'appel réseau échoue,
    // pour ne jamais laisser l'app dans un état "session fantôme".
    await remoteDataSource.logout();
    await localDataSource.clearSession();
    return const Right(null);
  }

  @override
  Future<Either<Failure, UserEntity?>> getCurrentUser() async {
    try {
      final user = await localDataSource.getCachedUserSession();
      return Right(user);
    } on CacheException {
      // Pas d'erreur ici : l'absence de session est un état normal
      // (utilisateur jamais connecté) -> on retourne simplement `null`.
      return const Right(null);
    }
  }
}
