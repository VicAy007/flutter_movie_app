# 🎬 Flutter Movie App — Clean Architecture / Feature-First

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)
![Architecture](https://img.shields.io/badge/Architecture-Clean%20%2F%20Feature--First-6A1B9A)
![State Management](https://img.shields.io/badge/State-Riverpod-3F51B5)
![Offline First](https://img.shields.io/badge/Offline-First-orange)
![License](https://img.shields.io/badge/License-MIT-green)

Application Flutter complète, connectée à une **API REST réelle (TMDB)** et à un
**backend d'authentification JWT (Supabase)**, conçue en **Clean Architecture /
Feature-First**, avec **cache local**, **mode hors-ligne** et **gestion
d'erreurs réseau explicite**.

---

## 📱 Présentation du projet

Ce projet est une application de découverte de films :

| Fonctionnalité | Détail |
|---|---|
| 🔐 **Authentification JWT** | Login / Register / Logout via Supabase Auth, avec refresh token automatique |
| 🎞️ **3 écrans de données** | Films populaires (grille), Détail d'un film, Favoris (données locales) |
| 💾 **Cache local** | Hive : chaque appel API réussi met à jour le cache local |
| 📴 **Mode hors-ligne** | Bascule automatique et transparente sur le cache si le réseau est indisponible |
| ⚠️ **Gestion d'erreurs réseau** | Messages utilisateur explicites selon le type d'échec (réseau / serveur / session expirée / aucune donnée) |

### Fonctionnalités clés

- Authentification complète (login / register / logout) avec tokens JWT stockés
  de façon sécurisée (`flutter_secure_storage`).
- Rafraîchissement automatique et transparent du token via un intercepteur Dio
  dédié, avec retry de la requête originale.
- Récupération de données depuis l'API TMDB (films populaires, détail, recherche).
- Stratégie **offline-first** : API en priorité si le réseau est disponible,
  fallback automatique sur le cache Hive sinon, et exception explicite si
  ni l'un ni l'autre ne peut fournir de données.
- Écran "Favoris" 100% local, illustrant la persistance Hive indépendamment
  du réseau.
- Suite de tests unitaires sur la couche Repository (succès API+cache,
  fallback offline, échec total) avec `mocktail`.

---

## 🏗️ Architecture & choix techniques

### Structure Feature-First / Clean Architecture

Chaque fonctionnalité (`auth`, `movies`) est un module autonome, découpé en
3 couches strictement séparées (Domain / Data / Presentation) :

```
lib/
├── core/                              # Code transverse, partagé entre features
│   ├── constants/
│   │   └── api_constants.dart         # URLs, clés API (.env), noms des box Hive
│   ├── error/
│   │   ├── exceptions.dart            # Exceptions "bas niveau" (datasources)
│   │   └── failures.dart              # Failures "haut niveau" (Domain/Presentation)
│   ├── network/
│   │   ├── dio_client.dart            # Configuration centralisée de Dio
│   │   ├── auth_interceptor.dart      # Injection JWT + refresh automatique
│   │   └── network_info.dart          # Détection de connectivité
│   └── di/
│       └── providers.dart             # Composition root (assemblage Riverpod)
│
├── features/
│   ├── auth/
│   │   ├── domain/
│   │   │   ├── entities/user_entity.dart
│   │   │   ├── repositories/auth_repository.dart      # Contrat abstrait
│   │   │   └── usecases/{login,register,logout}_usecase.dart
│   │   ├── data/
│   │   │   ├── models/user_model.dart                 # JSON + Hive
│   │   │   ├── datasources/
│   │   │   │   ├── auth_remote_datasource.dart         # Supabase Auth
│   │   │   │   └── auth_local_datasource.dart          # Hive + Secure Storage
│   │   │   └── repositories/auth_repository_impl.dart  # Implémentation concrète
│   │   └── presentation/
│   │       ├── providers/auth_provider.dart            # StateNotifier Riverpod
│   │       └── screens/login_screen.dart
│   │
│   └── movies/
│       ├── domain/
│       │   ├── entities/movie_entity.dart
│       │   ├── repositories/movie_repository.dart      # Contrat abstrait
│       │   └── usecases/{get_popular_movies,get_movie_details}.dart
│       ├── data/
│       │   ├── models/movie_model.dart                 # JSON + Hive
│       │   ├── datasources/
│       │   │   ├── movie_remote_datasource.dart         # API TMDB (Dio)
│       │   │   └── movie_local_datasource.dart          # Cache Hive
│       │   └── repositories/movie_repository_impl.dart  # Logique offline-first
│       └── presentation/
│           ├── providers/movie_provider.dart
│           └── screens/
│               ├── movies_list_screen.dart              # Écran 1
│               ├── movie_detail_screen.dart              # Écran 2
│               └── favorites_screen.dart                 # Écran 3
│
├── main.dart                          # Bootstrap : Hive, Supabase, .env, routage
└── ...

test/
└── features/
    ├── movies/data/repositories/movie_repository_impl_test.dart
    └── auth/data/repositories/auth_repository_impl_test.dart
```

**Flux de dépendances** (règle d'or de la Clean Architecture) :

```
Presentation  ──depends on──▶  Domain  ◀──depends on──  Data
   (Riverpod)                (entités,               (Models, Datasources,
                            contrats abstraits)        implémentations)
```

Le Domain ne dépend **jamais** de Data ou Presentation. C'est ce qui permet de
tester la logique métier (`MovieRepositoryImpl`) sans Flutter, sans Dio réel et
sans Hive réel, uniquement avec des mocks (`mocktail`).

### Pourquoi le Repository Pattern ?

Le Repository fait office de **frontière unique** entre le Domain et le monde
extérieur (API, cache, etc.) :

- Le Domain (`MovieRepository`, l'interface) ignore totalement si les données
  viennent de TMDB ou de Hive.
- L'implémentation (`MovieRepositoryImpl`) est le **seul endroit** où vit la
  logique "essaie l'API, sinon retombe sur le cache, sinon lève une erreur
  explicite" — cette logique n'est dupliquée ni dans l'UI ni dans les
  use cases.
- Cela rend le remplacement d'une source de données (ex: migrer de TMDB à un
  backend interne) transparent pour tout le reste de l'application.
- Cela rend la couche testable en isolation via l'injection de mocks pour
  `MovieRemoteDataSource`, `MovieLocalDataSource` et `NetworkInfo`.

---

## 🔌 APIs & Backend utilisés

### TMDB (The Movie Database) — données films

| Endpoint | Usage |
|---|---|
| `GET /movie/popular` | Liste des films populaires (écran 1) |
| `GET /movie/{id}` | Détail d'un film (écran 2) |
| `GET /search/movie` | Recherche de films |

Toutes les requêtes sont authentifiées via `api_key` (clé TMDB, voir
`.env.example`). Documentation officielle : https://developer.themoviedb.org/

### Supabase — authentification JWT

Le flux d'authentification repose sur `supabase_flutter`, qui gère nativement :

1. **Login/Register** : `POST /auth/v1/token` (email + mot de passe) →
   renvoie `access_token` (JWT, courte durée de vie) + `refresh_token`
   (longue durée de vie).
2. **Stockage sécurisé** : les deux tokens sont écrits dans
   `flutter_secure_storage` (Keychain iOS / Keystore Android), jamais en
   clair dans Hive.
3. **Requêtes authentifiées** : `AuthInterceptor` (Dio) injecte
   automatiquement `Authorization: Bearer <access_token>` sur chaque appel.
4. **Refresh automatique** : si une requête échoue en `401`, l'intercepteur
   appelle `POST /auth/v1/token?grant_type=refresh_token` via un client Dio
   **dédié et sans intercepteur** (pour éviter toute récursion), obtient un
   nouveau `access_token`, puis **rejoue automatiquement** la requête
   originale — invisible pour l'appelant.
5. **Échec du refresh** (refresh token également expiré) : purge des tokens
   + callback `onAuthFailure` → l'état d'authentification global
   (`authStateProvider`) est invalidé → l'UI redirige automatiquement vers
   `LoginScreen`.

---

## ⚙️ Configuration et lancement

### Prérequis

- Flutter SDK ≥ 3.22 (Dart ≥ 3.3)
- Un compte [TMDB](https://www.themoviedb.org/) (clé API gratuite)
- Un projet [Supabase](https://supabase.com/) (gratuit) avec l'authentification
  par email/mot de passe activée

### Installation

```bash
git clone https://github.com/<votre-utilisateur>/flutter_movie_app.git
cd flutter_movie_app

# Installation des dépendances
flutter pub get
```

### Variables d'environnement

Copier le fichier d'exemple et renseigner vos propres clés :

```bash
cp .env.example .env
```

```env
TMDB_API_KEY=votre_cle_api_tmdb
TMDB_BASE_URL=https://api.themoviedb.org/3
TMDB_IMAGE_BASE_URL=https://image.tmdb.org/t/p/w500

SUPABASE_URL=https://xxxxxxxxxxxx.supabase.co
SUPABASE_ANON_KEY=votre_cle_anon_supabase
```

> ⚠️ Le fichier `.env` est listé dans `.gitignore` et ne doit **jamais** être
> commité. Seul `.env.example` est versionné.

### Génération de code (Hive / JSON)

Les adapters Hive (`*.g.dart`) sont générés via `build_runner` :

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

À relancer à chaque modification d'un modèle annoté `@HiveType` /
`@HiveField`.

### Lancement de l'application

```bash
flutter run
```

---

## 📴 Stratégie de cache & mode hors-ligne

La logique offline-first est centralisée dans `MovieRepositoryImpl` (couche
Data) et suit systématiquement cette cascade :

```
                 ┌─────────────────────┐
                 │  Appel du Repository │
                 └──────────┬───────────┘
                            │
                 Réseau disponible ?
                    │                │
                   OUI              NON
                    │                │
          ┌─────────▼────────┐       │
          │  Appel API (Dio)  │       │
          └─────────┬─────────┘       │
                     │                │
        ┌────────────┼───────────┐    │
     Succès      Erreur réseau  Erreur serveur/401
        │            │               │
        ▼            ▼               ▼
  Met à jour     ┌────────────┐  Propage directement
  le cache Hive  │ Cache Hive  │  (ServerFailure /
  puis retourne  │ disponible ?│   UnauthorizedFailure)
  les données    └──────┬──────┘  → pas de fallback
  fraîches         OUI │ NON       cache, car ce n'est
                        │  │       pas un problème de
                  ┌─────▼┐ ▼       connectivité
                  │Retour│ NoDataFailure
                  │cache │ (exception explicite,
                  └──────┘  ni API ni cache dispo)
```

Points clés :

- **Écriture systématique du cache** : chaque succès d'appel API met à jour
  Hive (`localDataSource.cachePopularMovies(...)`), garantissant que la
  prochaine consultation hors-ligne dispose des données les plus récentes
  possibles.
- **Distinction erreur réseau vs erreur métier** : une erreur serveur (500)
  ou une session expirée (401) n'entraîne **pas** de fallback sur le cache —
  seule une vraie coupure réseau (`NetworkException`) déclenche la bascule.
  Cela évite d'afficher silencieusement de vieilles données quand le vrai
  problème est ailleurs (ex: token invalide).
- **Exception explicite en dernier recours** : si ni l'API ni le cache ne
  peuvent répondre, `NoDataFailure` est retourné et traduit en message
  utilisateur clair côté UI ("Aucune connexion et aucune donnée hors-ligne
  disponible pour l'instant.").
- **Bandeau UI dédié** : `MoviesListScreen` affiche un bandeau
  "📴 Mode hors-ligne : affichage des données en cache." dès que les données
  proviennent du cache plutôt que d'un appel réseau frais.

---

## ✅ Tests

### Lancer la suite de tests

```bash
flutter test
```

### Avec couverture de code

```bash
flutter test --coverage
# Génère coverage/lcov.info

# Rapport HTML (nécessite lcov : `apt install lcov` / `brew install lcov`)
genhtml coverage/lcov.info -o coverage/html
open coverage/html/index.html
```

### Contenu de la suite de tests

`test/features/movies/data/repositories/movie_repository_impl_test.dart`
couvre, avec `mocktail`, les 3 scénarios exigés (et plus) sur
`MovieRepositoryImpl` :

1. ✅ Succès de la récupération via l'API **et** mise en cache effective.
2. ✅ Bascule automatique sur le cache local quand l'appareil est hors-ligne.
3. ✅ Bascule sur le cache quand le réseau était annoncé disponible mais que
   l'appel échoue en cours de route (`NetworkException`).
4. ✅ Levée d'un `NoDataFailure` explicite quand ni l'API ni le cache ne
   peuvent fournir de données.
5. ✅ Propagation d'un `ServerFailure` **sans** tentative de fallback cache
   en cas d'erreur serveur (le cache n'est pas interrogé).

`test/features/auth/data/repositories/auth_repository_impl_test.dart` couvre
le login réussi avec mise en cache de session, l'échec avec identifiants
invalides, et la lecture d'une session absente.

---

## 📦 Stack technique récapitulative

| Domaine | Choix |
|---|---|
| Architecture | Feature-First + Clean Architecture (Data/Domain/Presentation) |
| État | Riverpod (`flutter_riverpod`) |
| Réseau | Dio + intercepteur JWT custom |
| Auth | Supabase Auth (JWT + refresh token natif) |
| Cache local | Hive (+ `flutter_secure_storage` pour les tokens) |
| Gestion d'erreurs | `dartz` (`Either<Failure, T>`) |
| Tests | `flutter_test` + `mocktail` |

---

## 📄 Licence

MIT — libre d'utilisation et de modification.
