import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/connectivity_provider.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/services/image_store.dart';
import 'package:vigiconso/services/image_store_provider.dart';
import 'package:vigiconso/services/sync_service.dart';

import 'fake_connectivity.dart';
import 'test_database.dart';

class _NoopImageStore extends ImageStore {}

/// Contrôleur de sync factice : enregistre les appels, aucun réseau.
class FakeSyncController extends SyncController {
  FakeSyncController([this.initial = const SyncStatus()]);

  final SyncStatus initial;
  final List<bool> syncCalls = []; // valeur de `force` à chaque appel
  int resumeCalls = 0;
  int requestFailures = 0;
  int requestSuccesses = 0;

  @override
  SyncStatus build() => initial;

  void setStatus(SyncStatus s) => state = s;

  @override
  Future<SyncResult> sync({bool force = false}) async {
    syncCalls.add(force);
    return const SyncResult(success: true);
  }

  @override
  Future<void> onResume() async => resumeCalls++;

  @override
  Future<void> refreshStatus() async {}

  @override
  void reportRequestFailure() => requestFailures++;

  @override
  void reportRequestSuccess() => requestSuccesses++;
}

List<Override> offlineTestOverrides({
  LocalRappelStore? store,
  FakeConnectivity? connectivity,
  SyncStatus initial = const SyncStatus(),
  FakeSyncController? controller,
  ImageStore? imageStore,
}) {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final c = controller ?? FakeSyncController(initial);
  return [
    localRappelStoreProvider
        .overrideWithValue(store ?? LocalRappelStore(newTestDatabase())),
    connectivitySourceProvider
        .overrideWithValue(connectivity ?? FakeConnectivity()),
    imageStoreProvider.overrideWithValue(imageStore ?? _NoopImageStore()),
    syncControllerProvider.overrideWith(() => c),
  ];
}
