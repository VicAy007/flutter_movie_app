import 'package:equatable/equatable.dart';

/// Représentation "haut niveau" des erreurs, utilisée dans la couche Domain
/// et exposée à la Presentation via Either<Failure, T>. Contrairement aux
/// Exceptions (implémentation), les Failures sont des objets de valeur.
abstract class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Erreur serveur, veuillez réessayer.']);
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Pas de connexion internet.']);
}

class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Aucune donnée locale disponible.']);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.message = 'Session expirée.']);
}

/// Équivalent domain de NoDataAvailableException : ni l'API ni le cache
/// n'ont pu fournir de résultat.
class NoDataFailure extends Failure {
  const NoDataFailure([
    super.message = "Aucune donnée disponible, en ligne ou hors-ligne.",
  ]);
}
