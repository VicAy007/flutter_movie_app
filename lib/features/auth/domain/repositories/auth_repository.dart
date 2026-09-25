import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  });

  Future<Either<Failure, UserEntity>> register({
    required String email,
    required String password,
  });

  Future<Either<Failure, void>> logout();

  /// Retourne l'utilisateur actuellement authentifié à partir de la session
  /// persistée localement (utile pour maintenir la connexion entre les
  /// lancements de l'app, y compris hors-ligne).
  Future<Either<Failure, UserEntity?>> getCurrentUser();
}
