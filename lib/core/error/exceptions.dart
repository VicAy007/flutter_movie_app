/// Exceptions "bas niveau" levées par les datasources (remote/local).
/// Elles sont ensuite capturées par les Repository et transformées en [Failure].

/// Levée par le datasource distant en cas d'échec réseau (timeout, pas de connexion,
/// DNS, etc.) — distincte d'une erreur HTTP métier (4xx/5xx).
class NetworkException implements Exception {
  final String message;
  const NetworkException([this.message = 'Aucune connexion réseau disponible.']);

  @override
  String toString() => 'NetworkException: $message';
}

/// Levée par le datasource distant quand le serveur répond avec une erreur
/// (4xx / 5xx), avec le code HTTP conservé pour affichage/diagnostic.
class ServerException implements Exception {
  final String message;
  final int? statusCode;
  const ServerException({this.message = 'Erreur serveur.', this.statusCode});

  @override
  String toString() => 'ServerException($statusCode): $message';
}

/// Levée quand l'utilisateur n'est plus authentifié (token invalide/expiré
/// et refresh impossible) -> doit déclencher une redirection vers le login.
class UnauthorizedException implements Exception {
  final String message;
  const UnauthorizedException([this.message = 'Session expirée, veuillez vous reconnecter.']);

  @override
  String toString() => 'UnauthorizedException: $message';
}

/// Levée par le datasource local (Hive) quand aucune donnée n'est présente
/// en cache pour la clé demandée.
class CacheException implements Exception {
  final String message;
  const CacheException([this.message = 'Aucune donnée en cache.']);

  @override
  String toString() => 'CacheException: $message';
}

/// Exception "de synthèse", explicite pour l'UI : levée par le Repository
/// lorsque NI l'API NI le cache local ne peuvent fournir de données.
/// C'est celle que la couche Presentation doit attraper pour afficher
/// un message clair du type "Impossible de charger les données, et aucune
/// version hors-ligne n'est disponible."
class NoDataAvailableException implements Exception {
  final String message;
  const NoDataAvailableException([
    this.message = "Impossible de récupérer les données : pas de réseau "
        "et aucune donnée en cache disponible.",
  ]);

  @override
  String toString() => 'NoDataAvailableException: $message';
}
