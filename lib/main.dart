import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import 'core/constants/api_constants.dart';
import 'features/auth/data/models/user_model.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/movies/data/models/movie_model.dart';
import 'features/movies/presentation/screens/favorites_screen.dart';
import 'features/movies/presentation/screens/movies_list_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Variables d'environnement (.env, non versionné — voir .env.example).
  await dotenv.load(fileName: '.env');

  // 2. Initialisation Supabase (Auth JWT + refresh token géré nativement).
  await supabase.Supabase.initialize(
    url: ApiConstants.supabaseUrl,
    anonKey: ApiConstants.supabaseAnonKey,
  );

  // 3. Initialisation Hive + enregistrement des adapters générés par
  //    build_runner (voir `flutter pub run build_runner build`).
  await Hive.initFlutter();
  Hive.registerAdapter(MovieModelAdapter());
  Hive.registerAdapter(UserModelAdapter());

  await Hive.openBox<MovieModel>(HiveBoxes.movies);
  await Hive.openBox(HiveBoxes.moviesMeta); // non typée : liste d'ids
  await Hive.openBox<UserModel>(HiveBoxes.userSession);
  await Hive.openBox<List>(HiveBoxes.favorites);

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return MaterialApp(
      title: 'Movie App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      // Routage minimal basé sur l'état d'authentification : redirige
      // automatiquement vers le login si le token est absent/invalide
      // (y compris suite à un forceLogout() déclenché par l'AuthInterceptor).
      home:
          authState.isAuthenticated ? const _HomeShell() : const LoginScreen(),
    );
  }
}

/// Coquille avec navigation par onglets entre les 3 écrans de données
/// exigés par le cahier des charges (Films populaires / Détail via tap /
/// Favoris).
class _HomeShell extends StatefulWidget {
  const _HomeShell();

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _index = 0;

  static const _screens = [MoviesListScreen(), FavoritesScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.movie), label: 'Films'),
          NavigationDestination(icon: Icon(Icons.favorite), label: 'Favoris'),
        ],
      ),
    );
  }
}
