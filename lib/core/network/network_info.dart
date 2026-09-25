import 'package:connectivity_plus/connectivity_plus.dart';

/// Abstraction de la vérification réseau, injectée dans les Repository pour
/// décider s'il faut tenter l'appel API ou basculer directement en cache.
/// Interface + implémentation séparées pour permettre le mock dans les tests.
abstract class NetworkInfo {
  Future<bool> get isConnected;
}

class NetworkInfoImpl implements NetworkInfo {
  final Connectivity connectivity;
  const NetworkInfoImpl(this.connectivity);

  @override
  Future<bool> get isConnected async {
    final result = await connectivity.checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }
}
