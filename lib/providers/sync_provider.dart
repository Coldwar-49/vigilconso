// OFFL-02 / OFFL-03 — orchestration de la synchronisation au premier plan.
// Déclencheurs : lancement, retour au premier plan, retour du réseau (D-09).
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/connectivity_provider.dart';
import 'package:vigiconso/services/image_store_provider.dart';
import 'package:vigiconso/services/sync_service.dart';
import 'package:vigiconso/services/widget_payload.dart';
import 'package:vigiconso/services/widget_service.dart';

final syncServiceProvider = Provider<SyncService>((ref) => SyncService(
      ref.watch(localRappelStoreProvider),
      images: ref.watch(imageStoreProvider),
    ));

/// Rafraîchisseur du widget écran d'accueil (D-02), injectable en test.
final widgetRefresherProvider =
    Provider<WidgetRefresher>((ref) => WidgetSync.refresh);

class SyncSuccessTick extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

/// Incrémenté après chaque SyncController.sync() réellement réussi (non
/// ignoré) de cette session. Jamais touché par build(), refreshStatus(),
/// le rechargement de statut d'onResume() ni par une sync échouée/ignorée.
final syncSuccessTickProvider =
    NotifierProvider<SyncSuccessTick, int>(SyncSuccessTick.new);

class SyncController extends Notifier<SyncStatus> {
  static const throttle = Duration(minutes: 5);
  static const _reconnectDebounce = Duration(seconds: 2);
  static const _reconnectMinInterval = Duration(seconds: 30);
  static const _failureMessage =
      'Synchronisation impossible. Vérifiez votre connexion.';

  Future<SyncResult>? _inFlight;
  StreamSubscription<List<ConnectivityResult>>? _sub;
  Timer? _connectedTimer;
  Timer? _cooldownTimer;
  bool _wasDisconnected = false;
  bool _offlineFromRequest = false;
  bool _disposed = false;

  @override
  SyncStatus build() {
    _disposed = false;
    final source = ref.read(connectivitySourceProvider);
    _sub = source.changes().listen(_onConnectivity, onError: (_) {});
    ref.onDispose(() {
      _disposed = true;
      _sub?.cancel();
      _connectedTimer?.cancel();
      _cooldownTimer?.cancel();
    });
    Future.microtask(_init);
    return const SyncStatus();
  }

  Future<void> _init() async {
    try {
      final c = await ref.read(connectivitySourceProvider).current();
      if (_disposed) return;
      _applyCurrent(c);
    } catch (_) {}
    await refreshStatus();
  }

  /// Applique un `current()` lu : connecté efface noConnectivity (W-1).
  void _applyCurrent(List<ConnectivityResult> c) {
    if (isDisconnected(c)) {
      _wasDisconnected = true;
      state = state.copyWith(offline: true, noConnectivity: true);
    } else {
      _wasDisconnected = false;
      if (state.noConnectivity) state = state.copyWith(noConnectivity: false);
    }
  }

  void _onConnectivity(List<ConnectivityResult> c) {
    if (_disposed) return;
    if (isDisconnected(c)) {
      _connectedTimer?.cancel();
      _wasDisconnected = true;
      state = state.copyWith(offline: true, noConnectivity: true);
      return;
    }
    _connectedTimer?.cancel();
    _connectedTimer = Timer(_reconnectDebounce, _onReconnected);
  }

  void _onReconnected() {
    if (_disposed || !_wasDisconnected) return;
    _wasDisconnected = false;
    state = state.copyWith(noConnectivity: false, offline: false);
    _offlineFromRequest = false;
    if (_cooldownTimer?.isActive ?? false) return;
    _cooldownTimer = Timer(_reconnectMinInterval, () {});
    unawaited(sync(force: true));
  }

  Future<void> refreshStatus() async {
    try {
      final store = ref.read(localRappelStoreProvider);
      final last = await store.lastSuccessAt();
      final empty = await store.isEmpty();
      if (_disposed) return;
      state = state.copyWith(lastSuccessAt: last, localEmpty: empty);
    } catch (_) {}
  }

  Future<void> onResume() async {
    try {
      final c = await ref.read(connectivitySourceProvider).current();
      if (_disposed) return;
      _applyCurrent(c);
    } catch (_) {}
    await refreshStatus();
    await sync();
  }

  Future<SyncResult> sync({bool force = false}) {
    final running = _inFlight;
    if (running != null) return running;
    final f = _doSync(force).whenComplete(() => _inFlight = null);
    _inFlight = f;
    return f;
  }

  /// D-02 : un échec du widget ne change jamais le résultat de la synchro.
  Future<void> _refreshWidget() async {
    try {
      await ref.read(widgetRefresherProvider)(
          ref.read(localRappelStoreProvider));
    } catch (e) {
      debugPrint('Widget refresh: $e');
    }
  }

  Future<SyncResult> _doSync(bool force) async {
    List<ConnectivityResult> current;
    try {
      current = await ref.read(connectivitySourceProvider).current();
    } catch (_) {
      current = [ConnectivityResult.other];
    }
    _applyCurrent(current);
    await refreshStatus();

    final last = state.lastSuccessAt;
    if (!force &&
        !state.offline &&
        last != null &&
        DateTime.now().toUtc().difference(last.toUtc()) < throttle) {
      // WR-01 : un widget ajouté après la dernière synchro doit s'afficher.
      await _refreshWidget();
      return const SyncResult(success: true, skipped: true);
    }

    if (isDisconnected(current) && !force) {
      state = state.copyWith(offline: true, noConnectivity: true);
      return const SyncResult(
        success: false,
        error: _failureMessage,
        networkError: true,
      );
    }

    state = state.copyWith(phase: SyncPhase.syncing);
    final SyncResult result;
    try {
      // Ne pas attendre result.imagePrefetch : il continue en arrière-plan.
      result = await ref
          .read(syncServiceProvider)
          .sync(allowImagePrefetch: allowsImagePrefetch(current));
    } catch (_) {
      if (!_disposed) {
        state = state.copyWith(
          phase: SyncPhase.failed,
          offline: state.noConnectivity,
          errorMessage: _failureMessage,
        );
      }
      return const SyncResult(success: false, error: _failureMessage);
    }
    if (_disposed) return result;
    await refreshStatus();
    if (result.success) {
      _offlineFromRequest = false;
      state = state.copyWith(
        phase: SyncPhase.idle,
        offline: false,
        clearError: true,
      );
      await _refreshWidget();
      if (_disposed) return result;
      if (!result.skipped) {
        ref.read(syncSuccessTickProvider.notifier).bump();
      }
    } else {
      state = state.copyWith(
        phase: SyncPhase.failed,
        offline: result.networkError || state.noConnectivity,
        errorMessage: _failureMessage,
      );
    }
    return result;
  }

  /// Une requête d'écran est retombée sur les données locales (D-14).
  void reportRequestFailure() {
    _offlineFromRequest = true;
    state = state.copyWith(offline: true);
  }

  /// Une requête d'écran a reçu un vrai HTTP 200. Ne touche jamais à phase.
  void reportRequestSuccess() {
    if (!state.noConnectivity && (state.offline || _offlineFromRequest)) {
      _offlineFromRequest = false;
      if (state.offline) state = state.copyWith(offline: false);
    }
  }
}

final syncControllerProvider =
    NotifierProvider<SyncController, SyncStatus>(SyncController.new);
