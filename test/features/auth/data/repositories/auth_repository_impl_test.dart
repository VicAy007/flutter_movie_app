import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:flutter_movie_app/core/error/exceptions.dart';
import 'package:flutter_movie_app/core/error/failures.dart';
import 'package:flutter_movie_app/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:flutter_movie_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:flutter_movie_app/features/auth/data/models/user_model.dart';
import 'package:flutter_movie_app/features/auth/data/repositories/auth_repository_impl.dart';

class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class MockAuthLocalDataSource extends Mock implements AuthLocalDataSource {}

void main() {
  late AuthRepositoryImpl repository;
  late MockAuthRemoteDataSource mockRemote;
  late MockAuthLocalDataSource mockLocal;

  const tUser = UserModel(
    hiveUserId: 'uid-123',
    hiveEmail: 'test@example.com',
    hiveAccessToken: 'access-token',
    hiveRefreshToken: 'refresh-token',
  );

  setUp(() {
    mockRemote = MockAuthRemoteDataSource();
    mockLocal = MockAuthLocalDataSource();
    repository = AuthRepositoryImpl(remoteDataSource: mockRemote, localDataSource: mockLocal);
  });

  test('login : doit retourner un UserEntity et mettre en cache la session en cas de succès', () async {
    when(() => mockRemote.login(email: any(named: 'email'), password: any(named: 'password')))
        .thenAnswer((_) async => tUser);
    when(() => mockLocal.cacheUserSession(any())).thenAnswer((_) async {});

    final result = await repository.login(email: 'test@example.com', password: 'secret123');

    expect(result, const Right(tUser));
    verify(() => mockLocal.cacheUserSession(tUser)).called(1);
  });

  test('login : doit retourner un ServerFailure si les identifiants sont invalides', () async {
    when(() => mockRemote.login(email: any(named: 'email'), password: any(named: 'password')))
        .thenThrow(const ServerException(message: 'Identifiants invalides', statusCode: 400));

    final result = await repository.login(email: 'test@example.com', password: 'wrong');

    expect(result.isLeft(), true);
    result.fold((f) => expect(f, isA<ServerFailure>()), (_) => fail('devrait être un Left'));
    verifyNever(() => mockLocal.cacheUserSession(any()));
  });

  test('getCurrentUser : doit retourner null (sans erreur) si aucune session n\'est en cache', () async {
    when(() => mockLocal.getCachedUserSession()).thenThrow(const CacheException());

    final result = await repository.getCurrentUser();

    expect(result, const Right<Failure, UserModel?>(null));
  });
}
