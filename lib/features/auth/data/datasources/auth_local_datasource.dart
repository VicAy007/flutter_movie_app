import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';

import '../../../../core/error/exceptions.dart';
import '../models/user_model.dart';

/// Persiste la session utilisateur :
///  - profil (id/email) dans Hive, pour un accès rapide hors-ligne.
///  - tokens JWT dans FlutterSecureStorage (chiffré), jamais dans Hive en
///    clair, pour raisons de sécurité.
abstract class AuthLocalDataSource {
  Future<void> cacheUserSession(UserModel user);
  Future<UserModel> getCachedUserSession();
  Future<void> clearSession();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final Box<UserModel> userBox;
  final FlutterSecureStorage secureStorage;

  const AuthLocalDataSourceImpl({required this.userBox, required this.secureStorage});

  static const _sessionKey = 'current_user';

  @override
  Future<void> cacheUserSession(UserModel user) async {
    await userBox.put(_sessionKey, user);
    await secureStorage.write(key: 'access_token', value: user.accessToken);
    await secureStorage.write(key: 'refresh_token', value: user.refreshToken);
  }

  @override
  Future<UserModel> getCachedUserSession() async {
    final cached = userBox.get(_sessionKey);
    if (cached == null) {
      throw const CacheException('Aucune session utilisateur en cache.');
    }
    return cached;
  }

  @override
  Future<void> clearSession() async {
    await userBox.delete(_sessionKey);
    await secureStorage.delete(key: 'access_token');
    await secureStorage.delete(key: 'refresh_token');
  }
}
