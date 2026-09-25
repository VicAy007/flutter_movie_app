import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/api_constants.dart';
import 'auth_interceptor.dart';

/// Fabrique et configure les instances Dio utilisées dans l'application.
///
/// Deux instances distinctes sont exposées :
///  - [dio] : client "principal", muni de l'[AuthInterceptor] (injection de
///    token + refresh automatique). C'est celui utilisé par les datasources.
///  - [refreshDio] : client "nu" sans intercepteur, utilisé UNIQUEMENT par
///    l'AuthInterceptor pour l'appel de rafraîchissement du token, afin
///    d'éviter toute récursion (un 401 sur le refresh appellerait sinon
///    l'intercepteur lui-même indéfiniment).
class DioClient {
  final FlutterSecureStorage secureStorage;
  final OnAuthFailure onAuthFailure;

  late final Dio dio;
  late final Dio refreshDio;

  DioClient({
    required this.secureStorage,
    required this.onAuthFailure,
    String baseUrl = '',
  }) {
    final baseOptions = BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: ApiConstants.connectTimeout,
      receiveTimeout: ApiConstants.receiveTimeout,
      headers: {'Content-Type': 'application/json'},
    );

    refreshDio = Dio(baseOptions);

    dio = Dio(baseOptions)
      ..interceptors.addAll([
        AuthInterceptor(
          secureStorage: secureStorage,
          refreshDio: refreshDio,
          onAuthFailure: onAuthFailure,
        ),
        LogInterceptor(
          requestBody: false,
          responseBody: false,
          logPrint: (obj) {
            // En production, brancher ici un vrai logger (ex: `logger` package)
            // plutôt que print(), et désactiver ce LogInterceptor en release.
          },
        ),
      ]);
  }
}
