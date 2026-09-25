import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Callback exécuté quand le refresh token échoue -> l'app doit rediriger
/// l'utilisateur vers l'écran de login. Injecté depuis l'extérieur pour ne
/// pas coupler la couche réseau à la navigation (GoRouter, Navigator, etc.).
typedef OnAuthFailure = Future<void> Function();

/// Intercepteur Dio responsable de :
///  1. Injecter automatiquement le token JWT (Authorization: Bearer ...)
///     sur chaque requête sortante.
///  2. Détecter les réponses 401 (token expiré) et déclencher un
///     rafraîchissement du token via un `Dio` dédié (pour éviter la boucle
///     infinie d'intercepteurs sur le client principal).
///  3. Rejouer automatiquement la requête originale une fois le nouveau
///     token obtenu (retry transparent pour l'appelant).
///  4. Si le refresh échoue -> purge des tokens + callback [onAuthFailure]
///     pour rediriger vers le login.
class AuthInterceptor extends Interceptor {
  final FlutterSecureStorage secureStorage;
  final Dio refreshDio; // Client Dio "nu", sans intercepteur, dédié au refresh
  final String refreshEndpoint;
  final OnAuthFailure onAuthFailure;

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';

  // Évite les rafraîchissements concurrents si plusieurs requêtes échouent
  // en 401 en même temps (ex: 3 écrans qui chargent leurs données au démarrage).
  bool _isRefreshing = false;
  final List<Completer<void>> _pendingRequests = [];

  AuthInterceptor({
    required this.secureStorage,
    required this.refreshDio,
    required this.onAuthFailure,
    this.refreshEndpoint = '/auth/v1/token?grant_type=refresh_token',
  });

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await secureStorage.read(key: _accessTokenKey);
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isUnauthorized = err.response?.statusCode == 401;

    // On ne tente le refresh que sur 401, et jamais sur l'endpoint de refresh
    // lui-même (sinon boucle infinie si le refresh token est lui aussi expiré).
    final isRefreshCall = err.requestOptions.path.contains(refreshEndpoint);

    if (!isUnauthorized || isRefreshCall) {
      handler.next(err);
      return;
    }

    // Si un refresh est déjà en cours, on met la requête en attente.
    if (_isRefreshing) {
      final completer = Completer<void>();
      _pendingRequests.add(completer);
      await completer.future;
      return handler.resolve(await _retry(err.requestOptions));
    }

    _isRefreshing = true;
    try {
      final newToken = await _refreshToken();

      if (newToken == null) {
        // Refresh impossible -> purge + redirection login.
        await _clearTokens();
        await onAuthFailure();
        handler.next(err);
        return;
      }

      // Libère les requêtes qui attendaient le refresh.
      for (final c in _pendingRequests) {
        c.complete();
      }
      _pendingRequests.clear();

      // Rejoue la requête initiale avec le nouveau token.
      handler.resolve(await _retry(err.requestOptions));
    } catch (_) {
      await _clearTokens();
      await onAuthFailure();
      handler.next(err);
    } finally {
      _isRefreshing = false;
    }
  }

  /// Effectue l'appel de rafraîchissement du token via [refreshDio]
  /// (instance Dio sans intercepteur pour éviter toute récursion).
  Future<String?> _refreshToken() async {
    final refreshToken = await secureStorage.read(key: _refreshTokenKey);
    if (refreshToken == null) return null;

    try {
      final response = await refreshDio.post(
        refreshEndpoint,
        data: {'refresh_token': refreshToken},
      );

      final newAccessToken = response.data['access_token'] as String?;
      final newRefreshToken = response.data['refresh_token'] as String?;

      if (newAccessToken == null) return null;

      await secureStorage.write(key: _accessTokenKey, value: newAccessToken);
      if (newRefreshToken != null) {
        await secureStorage.write(key: _refreshTokenKey, value: newRefreshToken);
      }
      return newAccessToken;
    } on DioException {
      return null;
    }
  }

  Future<Response<dynamic>> _retry(RequestOptions requestOptions) async {
    final token = await secureStorage.read(key: _accessTokenKey);
    final options = Options(
      method: requestOptions.method,
      headers: {
        ...requestOptions.headers,
        'Authorization': 'Bearer $token',
      },
    );
    return refreshDio.request<dynamic>(
      requestOptions.path,
      data: requestOptions.data,
      queryParameters: requestOptions.queryParameters,
      options: options,
    );
  }

  Future<void> _clearTokens() async {
    await secureStorage.delete(key: _accessTokenKey);
    await secureStorage.delete(key: _refreshTokenKey);
  }
}
