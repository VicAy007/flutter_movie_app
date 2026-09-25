import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/movie_entity.dart';
import '../repositories/movie_repository.dart';

/// Use case = une seule responsabilité métier, appelable depuis la
/// Presentation (via un provider Riverpod) sans connaître les détails
/// d'implémentation du Repository.
class GetPopularMovies {
  final MovieRepository repository;
  const GetPopularMovies(this.repository);

  Future<Either<Failure, List<MovieEntity>>> call({int page = 1}) {
    return repository.getPopularMovies(page: page);
  }
}
