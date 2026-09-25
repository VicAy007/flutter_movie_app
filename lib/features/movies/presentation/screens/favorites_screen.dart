import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/di/providers.dart';
import '../../data/models/movie_model.dart';
import 'movie_detail_screen.dart';

/// Troisième écran de données exigé par le cahier des charges : il ne
/// consomme pas directement l'API mais illustre l'autre versant du mode
/// hors-ligne (des données 100% locales, disponibles sans aucun réseau).
/// La box `favorites_box` stocke uniquement les identifiants ; les objets
/// complets sont relus depuis `movies_box` (déjà peuplée par l'écran liste).
final favoriteIdsProvider = StateNotifierProvider<FavoriteIdsNotifier, List<int>>((ref) {
  return FavoriteIdsNotifier(Hive.box<List>(HiveBoxes.favorites));
});

class FavoriteIdsNotifier extends StateNotifier<List<int>> {
  final Box<List> box;
  static const _key = 'ids';

  FavoriteIdsNotifier(this.box) : super((box.get(_key) ?? []).cast<int>());

  Future<void> toggle(int movieId) async {
    final updated = List<int>.from(state);
    if (updated.contains(movieId)) {
      updated.remove(movieId);
    } else {
      updated.add(movieId);
    }
    await box.put(_key, updated);
    state = updated;
  }
}

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteIds = ref.watch(favoriteIdsProvider);
    final movieBox = ref.watch(movieBoxProvider);

    final favoriteMovies = favoriteIds
        .map((id) => movieBox.get('movie_$id'))
        .whereType<MovieModel>()
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Mes favoris')),
      body: favoriteMovies.isEmpty
          ? const Center(child: Text('Aucun favori pour le moment.'))
          : ListView.builder(
              itemCount: favoriteMovies.length,
              itemBuilder: (context, index) {
                final movie = favoriteMovies[index];
                return ListTile(
                  leading: movie.posterPath != null
                      ? Image.network(
                          '${ApiConstants.tmdbImageBaseUrl}${movie.posterPath}',
                          width: 48,
                          errorBuilder: (_, __, ___) => const Icon(Icons.movie),
                        )
                      : const Icon(Icons.movie),
                  title: Text(movie.title),
                  subtitle: Text('⭐ ${movie.voteAverage.toStringAsFixed(1)}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.favorite, color: Colors.red),
                    onPressed: () => ref.read(favoriteIdsProvider.notifier).toggle(movie.id),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => MovieDetailScreen(movieId: movie.id)),
                  ),
                );
              },
            ),
    );
  }
}
