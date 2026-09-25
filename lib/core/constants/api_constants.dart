import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Centralise toutes les constantes liées aux appels API.
/// Les valeurs sensibles proviennent du fichier `.env` (non versionné).
class ApiConstants {
  ApiConstants._();

  static String get tmdbBaseUrl => dotenv.env['TMDB_BASE_URL'] ?? '';
  static String get tmdbApiKey => dotenv.env['TMDB_API_KEY'] ?? '';
  static String get tmdbImageBaseUrl => dotenv.env['TMDB_IMAGE_BASE_URL'] ?? '';

  static String get supabaseUrl => dotenv.env['SUPABASE_URL'] ?? '';
  static String get supabaseAnonKey => dotenv.env['SUPABASE_ANON_KEY'] ?? '';

  // Endpoints TMDB
  static const String popularMovies = '/movie/popular';
  static const String movieDetails = '/movie'; // + /{id}
  static const String searchMovies = '/search/movie';

  // Timeouts
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);
}

/// Noms des boîtes Hive (cache local).
class HiveBoxes {
  HiveBoxes._();

  static const String movies = 'movies_box';
  static const String moviesMeta = 'movies_meta_box'; // stocke les listes d'ids (non typé)
  static const String favorites = 'favorites_box';
  static const String userSession = 'user_session_box';
}
