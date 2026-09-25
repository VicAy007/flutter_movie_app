import 'package:hive/hive.dart';

import '../../domain/entities/movie_entity.dart';

part 'movie_model.g.dart'; // généré par build_runner (hive_generator)

/// Model = Entity + sérialisation. Hérite de [MovieEntity] pour pouvoir être
/// utilisé partout où un MovieEntity est attendu (Domain/Presentation),
/// tout en ajoutant ce dont la couche Data a besoin (JSON <-> Dart, et
/// persistance Hive via TypeAdapter généré).
///
/// typeId : identifiant unique de l'adapter Hive pour ce modèle (doit être
/// unique dans tout le projet — voir la liste centralisée dans
/// `lib/core/constants/hive_type_ids.dart` en cas d'ajout d'autres modèles).
@HiveType(typeId: 0)
class MovieModel extends MovieEntity {
  @HiveField(0)
  final int hiveId;
  @HiveField(1)
  final String hiveTitle;
  @HiveField(2)
  final String hiveOverview;
  @HiveField(3)
  final String? hivePosterPath;
  @HiveField(4)
  final double hiveVoteAverage;
  @HiveField(5)
  final String? hiveReleaseDate; // stocké en ISO8601 (String) pour Hive

  const MovieModel({
    required this.hiveId,
    required this.hiveTitle,
    required this.hiveOverview,
    required this.hiveVoteAverage,
    this.hivePosterPath,
    this.hiveReleaseDate,
  }) : super(
          id: hiveId,
          title: hiveTitle,
          overview: hiveOverview,
          voteAverage: hiveVoteAverage,
          posterPath: hivePosterPath,
          releaseDate: null, // parsé via le getter ci-dessous
        );

  /// Parse paresseux de la date pour éviter de dupliquer la logique dans
  /// le constructeur `const`.
  @override
  DateTime? get releaseDate =>
      hiveReleaseDate != null ? DateTime.tryParse(hiveReleaseDate!) : null;

  /// Désérialisation depuis la réponse JSON de l'API TMDB.
  factory MovieModel.fromJson(Map<String, dynamic> json) {
    return MovieModel(
      hiveId: json['id'] as int,
      hiveTitle: json['title'] as String? ?? 'Titre inconnu',
      hiveOverview: json['overview'] as String? ?? '',
      hiveVoteAverage: (json['vote_average'] as num?)?.toDouble() ?? 0.0,
      hivePosterPath: json['poster_path'] as String?,
      hiveReleaseDate: json['release_date'] as String?,
    );
  }

  /// Sérialisation vers JSON (utile pour debug/tests, ou API d'écriture).
  Map<String, dynamic> toJson() {
    return {
      'id': hiveId,
      'title': hiveTitle,
      'overview': hiveOverview,
      'vote_average': hiveVoteAverage,
      'poster_path': hivePosterPath,
      'release_date': hiveReleaseDate,
    };
  }

  /// Construit un [MovieModel] à partir d'une [MovieEntity] générique
  /// (utile quand le Domain doit repasser par la couche Data, ex: mise en
  /// cache d'une entité déjà transformée).
  factory MovieModel.fromEntity(MovieEntity entity) {
    return MovieModel(
      hiveId: entity.id,
      hiveTitle: entity.title,
      hiveOverview: entity.overview,
      hiveVoteAverage: entity.voteAverage,
      hivePosterPath: entity.posterPath,
      hiveReleaseDate: entity.releaseDate?.toIso8601String(),
    );
  }
}
