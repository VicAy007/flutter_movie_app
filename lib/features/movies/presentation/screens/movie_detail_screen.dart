import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/di/providers.dart';
import '../../domain/entities/movie_entity.dart';

/// Provider "family" : un appel par movieId, avec le même mécanisme
/// online -> fallback cache -> NoDataFailure que la liste des films
/// populaires (voir GetMovieDetails -> MovieRepositoryImpl.getMovieDetails).
final movieDetailsProvider =
    FutureProvider.family<MovieEntity, int>((ref, movieId) async {
  final useCase = ref.watch(getMovieDetailsProvider);
  final result = await useCase(movieId);
  return result.fold(
    (failure) => throw Exception(failure.message),
    (movie) => movie,
  );
});

class MovieDetailScreen extends ConsumerWidget {
  final int movieId;
  const MovieDetailScreen({super.key, required this.movieId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailsAsync = ref.watch(movieDetailsProvider(movieId));

    return Scaffold(
      body: detailsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.grey),
                const SizedBox(height: 12),
                // error.toString() contient déjà le message explicite
                // remonté par le Repository (NoDataFailure, ServerFailure...).
                Text(error.toString().replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => ref.invalidate(movieDetailsProvider(movieId)),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
        data: (movie) => CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 320,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                background: movie.posterPath != null
                    ? CachedNetworkImage(
                        imageUrl: '${ApiConstants.tmdbImageBaseUrl}${movie.posterPath}',
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Container(color: Colors.grey),
                      )
                    : Container(color: Colors.grey),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(movie.title, style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 20),
                        const SizedBox(width: 4),
                        Text('${movie.voteAverage.toStringAsFixed(1)} / 10'),
                        if (movie.releaseDate != null) ...[
                          const SizedBox(width: 16),
                          Text('${movie.releaseDate!.year}'),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(movie.overview, style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
