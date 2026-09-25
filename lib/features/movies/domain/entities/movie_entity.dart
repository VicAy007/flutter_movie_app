import 'package:equatable/equatable.dart';

/// Entité métier pure : ne connaît ni JSON ni Hive. C'est ce que manipulent
/// le Domain et la Presentation. Les Models (couche Data) en héritent et
/// ajoutent la sérialisation.
class MovieEntity extends Equatable {
  final int id;
  final String title;
  final String overview;
  final String? posterPath;
  final double voteAverage;
  final DateTime? releaseDate;

  const MovieEntity({
    required this.id,
    required this.title,
    required this.overview,
    required this.voteAverage,
    this.posterPath,
    this.releaseDate,
  });

  @override
  List<Object?> get props => [id, title, overview, posterPath, voteAverage, releaseDate];
}
