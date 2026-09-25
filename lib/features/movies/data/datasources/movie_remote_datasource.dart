import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../models/movie_model.dart';

/// Datasource distant : responsable UNIQUEMENT de parler à l'API TMDB via
/// Dio, et de traduire les erreurs Dio en Exceptions métier explicites
/// ([NetworkException], [ServerException], [UnauthorizedException]).
/// Ne connaît rien du cache local.
abstract class MovieRemoteDataSource {
  Future<List<MovieModel>> getPopularMovies({int page = 1});
  Future<MovieModel> getMovieDetails(int movieId);
  Future<List<MovieModel>> searchMovies(String query);
}

class MovieRemoteDataSourceImpl implements MovieRemoteDataSource {
  final Dio dio;
  const MovieRemoteDataSourceImpl(this.dio);

  @override
  Future<List<MovieModel>> getPopularMovies({int page = 1}) async {
    try {
      final response = await dio.get(
        ApiConstants.popularMovies,
        queryParameters: {'api_key': ApiConstants.tmdbApiKey, 'page': page},
      );
      final results = response.data['results'] as List;
      return results
          .map((json) => MovieModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<MovieModel> getMovieDetails(int movieId) async {
    try {
      final response = await dio.get(
        '${ApiConstants.movieDetails}/$movieId',
        queryParameters: {'api_key': ApiConstants.tmdbApiKey},
      );
      return MovieModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<List<MovieModel>> searchMovies(String query) async {
    try {
      final response = await dio.get(
        ApiConstants.searchMovies,
        queryParameters: {'api_key': ApiConstants.tmdbApiKey, 'query': query},
      );
      final results = response.data['results'] as List;
      return results
          .map((json) => MovieModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  /// Traduit une [DioException] (détail technique) en Exception métier
  /// explicite, seule chose que le Repository doit avoir à interpréter.
  Exception _mapDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return const NetworkException();
    }
    final statusCode = e.response?.statusCode;
    if (statusCode == 401) {
      return const UnauthorizedException();
    }
    return ServerException(
      message: e.response?.data?['status_message'] ?? 'Erreur serveur TMDB.',
      statusCode: statusCode,
    );
  }
}
