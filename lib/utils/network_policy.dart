import 'package:connectivity_plus/connectivity_plus.dart';

/// Aucune connexion (liste vide ou uniquement "none").
bool isDisconnected(List<ConnectivityResult> r) =>
    r.isEmpty || r.every((c) => c == ConnectivityResult.none);

/// Prefetch d'images autorisé sur Wi-Fi / ethernet uniquement (D-11).
bool allowsImagePrefetch(List<ConnectivityResult> r) =>
    (r.contains(ConnectivityResult.wifi) ||
        r.contains(ConnectivityResult.ethernet)) &&
    !r.contains(ConnectivityResult.mobile);
