import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:vigiconso/providers/connectivity_provider.dart';

class FakeConnectivity implements ConnectivitySource {
  FakeConnectivity([List<ConnectivityResult>? initial])
      : value = initial ?? [ConnectivityResult.wifi];

  /// Valeur renvoyée par current() ; modifiable sans événement.
  List<ConnectivityResult> value;
  final StreamController<List<ConnectivityResult>> _ctrl =
      StreamController<List<ConnectivityResult>>.broadcast(sync: true);

  /// Met à jour current() et émet un événement.
  void emit(List<ConnectivityResult> r) {
    value = r;
    _ctrl.add(r);
  }

  @override
  Future<List<ConnectivityResult>> current() async => value;

  @override
  Stream<List<ConnectivityResult>> changes() => _ctrl.stream;

  Future<void> close() => _ctrl.close();
}
