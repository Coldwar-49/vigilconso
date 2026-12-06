// OFFL-02 — abstraction de la connectivité (testable sans plugin natif).
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart' show MissingPluginException, PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:vigiconso/utils/network_policy.dart';

abstract class ConnectivitySource {
  Future<List<ConnectivityResult>> current();
  Stream<List<ConnectivityResult>> changes();
}

/// Enveloppe de `Connectivity()`. Une erreur de plugin donne `other`
/// (inconnu n'est pas hors ligne : une sync échouée révélera l'état réel).
class PlusConnectivitySource implements ConnectivitySource {
  PlusConnectivitySource([Connectivity? connectivity])
      : _connectivity = connectivity;

  final Connectivity? _connectivity;
  Connectivity get _c => _connectivity ?? Connectivity();

  @override
  Future<List<ConnectivityResult>> current() async {
    try {
      return await _c.checkConnectivity();
    } on MissingPluginException {
      return [ConnectivityResult.other];
    } on PlatformException {
      return [ConnectivityResult.other];
    }
  }

  @override
  Stream<List<ConnectivityResult>> changes() {
    try {
      return _c.onConnectivityChanged;
    } on MissingPluginException {
      return const Stream.empty();
    } on PlatformException {
      return const Stream.empty();
    }
  }
}

final connectivitySourceProvider =
    Provider<ConnectivitySource>((ref) => PlusConnectivitySource());
