import 'package:hive/hive.dart';

import '../../domain/entities/user_entity.dart';

part 'user_model.g.dart'; // généré par build_runner (hive_generator)

@HiveType(typeId: 1)
class UserModel extends UserEntity {
  @HiveField(0)
  final String hiveUserId;
  @HiveField(1)
  final String hiveEmail;
  @HiveField(2)
  final String hiveAccessToken;
  @HiveField(3)
  final String hiveRefreshToken;

  const UserModel({
    required this.hiveUserId,
    required this.hiveEmail,
    required this.hiveAccessToken,
    required this.hiveRefreshToken,
  }) : super(
          id: hiveUserId,
          email: hiveEmail,
          accessToken: hiveAccessToken,
          refreshToken: hiveRefreshToken,
        );

  /// Construction depuis la réponse Supabase Auth (`AuthResponse.session`).
  factory UserModel.fromSupabaseSession({
    required String id,
    required String email,
    required String accessToken,
    required String refreshToken,
  }) {
    return UserModel(
      hiveUserId: id,
      hiveEmail: email,
      hiveAccessToken: accessToken,
      hiveRefreshToken: refreshToken,
    );
  }
}
