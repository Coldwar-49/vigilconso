import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/providers/connectivity_provider.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/services/sync_service.dart';
import 'package:vigiconso/widgets/sync_trigger_host.dart';

import 'helpers/fake_connectivity.dart';
import 'helpers/offline_overrides.dart';
import 'helpers/test_database.dart';

class _Store extends LocalRappelStore {
  _Store() : super(newTestDatabase());
  @override
  Future<DateTime?> lastSuccessAt() async => null;
  @override
  Future<bool> isEmpty() async => false;
}

class _RecentStore extends _Store {
  @override
  Future<DateTime?> lastSuccessAt() async => DateTime.now().toUtc();
}

class _Service extends SyncService {
  _Service(super.store, this.result);
  final SyncResult result;
  @override
  Future<SyncResult> sync({bool allowImagePrefetch = false}) async => result;
}

ProviderContainer _container(
  SyncResult result,
  Future<void> Function(LocalRappelStore) refresher,
) {
  final store = _Store();
  return ProviderContainer(overrides: [
    localRappelStoreProvider.overrideWithValue(store),
    connectivitySourceProvider.overrideWithValue(FakeConnectivity()),
    syncServiceProvider.overrideWithValue(_Service(store, result)),
    widgetRefresherProvider.overrideWithValue(refresher),
  ]);
}

void main() {
  test('synchro réussie : refresher appelé une fois', () async {
    var calls = 0;
    final c = _container(
        const SyncResult(success: true, recordCount: 1), (_) async => calls++);
    addTearDown(c.dispose);
    final r = await c.read(syncControllerProvider.notifier).sync(force: true);
    expect(r.success, isTrue);
    expect(calls, 1);
  });

  test('synchro échouée : refresher non appelé', () async {
    var calls = 0;
    final c = _container(
        const SyncResult(success: false, error: 'x'), (_) async => calls++);
    addTearDown(c.dispose);
    await c.read(syncControllerProvider.notifier).sync(force: true);
    expect(calls, 0);
  });

  test('refresher qui lève : résultat inchangé', () async {
    final c = _container(const SyncResult(success: true, recordCount: 1),
        (_) async => throw StateError('boom'));
    addTearDown(c.dispose);
    final r = await c.read(syncControllerProvider.notifier).sync(force: true);
    expect(r.success, isTrue);
    expect(c.read(syncSuccessTickProvider), 1);
  });

  test('synchro ignorée (throttle) : refresher appelé, tick inchangé',
      () async {
    var calls = 0;
    final store = _RecentStore();
    final c = ProviderContainer(overrides: [
      localRappelStoreProvider.overrideWithValue(store),
      connectivitySourceProvider.overrideWithValue(FakeConnectivity()),
      syncServiceProvider.overrideWithValue(
          _Service(store, const SyncResult(success: true, recordCount: 1))),
      widgetRefresherProvider.overrideWithValue((_) async => calls++),
    ]);
    addTearDown(c.dispose);
    final r = await c.read(syncControllerProvider.notifier).sync();
    expect(r.skipped, isTrue);
    expect(calls, 1);
    expect(c.read(syncSuccessTickProvider), 0);
  });

  test('résultat skipped du service : refresher appelé, tick inchangé',
      () async {
    var calls = 0;
    final c = _container(
        const SyncResult(success: true, skipped: true), (_) async => calls++);
    addTearDown(c.dispose);
    await c.read(syncControllerProvider.notifier).sync(force: true);
    expect(calls, 1);
    expect(c.read(syncSuccessTickProvider), 0);
  });

  testWidgets('SyncTriggerHost : refresher appelé au lancement',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...offlineTestOverrides(controller: FakeSyncController()),
        widgetRefresherProvider.overrideWithValue((_) async => calls++),
      ],
      child: const MaterialApp(home: SyncTriggerHost(child: Text('ok'))),
    ));
    await tester.pump();
    expect(calls, 1);
  });
}
