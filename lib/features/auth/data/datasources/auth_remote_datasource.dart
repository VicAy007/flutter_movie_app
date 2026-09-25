import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../../../core/error/exceptions.dart';
import '../models/user_model.dart';

/// Datasource distant Auth. Supabase gère nativement l'émission des tokens
/// JWT (access_token + refresh_token) et leur rafraîchissement côté serveur ;
/// ce datasource se contente de traduire ses réponses/erreurs vers nos
/// types métier ([UserModel] / Exceptions).
abstract class AuthRemoteDataSource {
  Future<UserModel> login({required String email, required String password});
  Future<UserModel> register({required String email, required String password});
  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final supabase.SupabaseClient client;
  const AuthRemoteDataSourceImpl(this.client);

  @override
  Future<UserModel> login({required String email, required String password}) async {
    try {
      final response = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return _mapSessionToUserModel(response);
    } on supabase.AuthException catch (e) {
      throw ServerException(message: e.message, statusCode: e.statusCode as int?);
    } catch (_) {
      throw const NetworkException();
    }
  }

  @override
  Future<UserModel> register({required String email, required String password}) async {
    try {
      final response = await client.auth.signUp(email: email, password: password);
      return _mapSessionToUserModel(response);
    } on supabase.AuthException catch (e) {
      throw ServerException(message: e.message, statusCode: e.statusCode as int?);
    } catch (_) {
      throw const NetworkException();
    }
  }

  @override
  Future<void> logout() async {
    try {
      await client.auth.signOut();
    } catch (_) {
      // Le logout local (purge du cache/token) doit réussir même si l'appel
      // réseau échoue : on ne relance pas d'exception bloquante ici, le
      // Repository se charge de toujours purger le stockage local.
    }
  }

  UserModel _mapSessionToUserModel(supabase.AuthResponse response) {
    final session = response.session;
    final user = response.user;
    if (session == null || user == null) {
      throw const ServerException(message: 'Réponse d\'authentification invalide.');
    }
    return UserModel.fromSupabaseSession(
      id: user.id,
      email: user.email ?? '',
      accessToken: session.accessToken,
      refreshToken: session.refreshToken ?? '',
    );
  }
}
