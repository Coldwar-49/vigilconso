import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/connectivity_provider.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/services/sync_service.dart';
import 'package:vigiconso/widgets/sync_status_banner.dart';
import 'package:vigiconso/widgets/sync_trigger_host.dart';

import 'helpers/fake_connectivity.dart';
import 'helpers/offline_overrides.dart';
import 'helpers/test_database.dart';

class _FakeStore extends LocalRappelStore {
  _FakeStore() : super(newTestDatabase());
  DateTime? last;
  bool empty = false;

  @override
  Future<DateTime?> lastSuccessAt() async => last;
  @override
  Future<bool> isEmpty() async => empty;
}

class _FakeService extends SyncService {
  _FakeService(super.store);
  int calls = 0;
  final List<bool> prefetch = [];
  SyncResult result = const SyncResult(success: true, recordCount: 3);
  Completer<void>? gate;

  @override
  Future<SyncResult> sync({bool allowImagePrefetch = false}) async {
    calls++;
    prefetch.add(allowImagePrefetch);
    if (gate != null) await gate!.future;
    if (result.success) {
      (store as _FakeStore).last = DateTime.now().toUtc();
    }
    return result;
  }
}

const _wifi = [ConnectivityResult.wifi];
const _mobile = [ConnectivityResult.mobile];
const _none = [ConnectivityResult.none];

class _Env {
  _Env([List<ConnectivityResult> initial = _wifi]) {
    conn = FakeConnectivity(initial);
    store = _FakeStore();
    service = _FakeService(store);
    container = ProviderContainer(overrides: [
      localRappelStoreProvider.overrideWithValue(store),
      connectivitySourceProvider.overrideWithValue(conn),
      syncServiceProvider.overrideWithValue(service),
    ]);
    ctrl = container.read(syncControllerProvider.notifier);
  }
  late FakeConnectivity conn;
  late _FakeStore store;
  late _FakeService service;
  late ProviderContainer container;
  late SyncController ctrl;
  SyncStatus get st => container.read(syncControllerProvider);
  void dispose() {
    container.dispose();
    conn.close();
  }
}

void _fake(String name, void Function(dynamic a, _Env Function([List<ConnectivityResult>]) mk) body) {
  test(name, () {
    fakeAsync((a) {
      final envs = <_Env>[];
      _Env mk([List<ConnectivityResult> i = _wifi]) {
        final e = _Env(i);
        envs.add(e);
        a.flushMicrotasks();
        return e;
      }

      body(a, mk);
      for (final e in envs) {
        e.dispose();
      }
    });
  });
}

void main() {
  group('SyncController', () {
    test('sync success: syncing -> idle, lastSuccessAt from store', () async {
      final e = _Env();
      await Future<void>.delayed(Duration.zero);
      final phases = <SyncPhase>[];
      e.container.listen(syncControllerProvider, (_, n) => phases.add(n.phase));
      final r = await e.ctrl.sync();
      expect(r.success, isTrue);
      expect(phases, contains(SyncPhase.syncing));
      expect(e.st.phase, SyncPhase.idle);
      expect(e.st.lastSuccessAt, isNotNull);
      expect(e.st.offline, isFalse);
      expect(e.st.localEmpty, isFalse);
      e.dispose();
    });

    test('W-4: syncSuccessTick bumped only by a real successful sync', () async {
      final e = _Env();
      int tick() => e.container.read(syncSuccessTickProvider);
      e.store.last = DateTime.now().toUtc();
      await Future<void>.delayed(Duration.zero);
      await e.ctrl.refreshStatus();
      expect(e.st.lastSuccessAt, isNotNull);
      expect(tick(), 0); // build/refreshStatus
      await e.ctrl.onResume(); // throttled -> skipped
      expect(e.service.calls, 0);
      expect(tick(), 0);
      e.service.result =
          const SyncResult(success: false, error: 'x', networkError: true);
      await e.ctrl.sync(force: true); // failed
      expect(tick(), 0);
      e.service.result = const SyncResult(success: true);
      await e.ctrl.sync(force: true);
      expect(tick(), 1);
      await e.ctrl.sync(); // throttled again
      expect(tick(), 1);
      e.dispose();
    });

    test('network failure: failed AND offline, last success kept', () async {
      final e = _Env();
      final old = DateTime.now().toUtc().subtract(const Duration(days: 1));
      e.store.last = old;
      e.service.result = const SyncResult(
          success: false, error: 'x', networkError: true);
      await e.ctrl.sync();
      expect(e.st.phase, SyncPhase.failed);
      expect(e.st.offline, isTrue);
      expect(e.st.lastSuccessAt, old);
      expect(e.st.errorMessage, isNotNull);
      e.dispose();
    });

    test('throttle 5 min, force bypasses (D-12)', () async {
      final e = _Env();
      await e.ctrl.sync();
      expect(e.service.calls, 1);
      final r = await e.ctrl.sync();
      expect(r.skipped, isTrue);
      expect(e.service.calls, 1);
      await e.ctrl.sync(force: true);
      expect(e.service.calls, 2);
      e.dispose();
    });

    test('single-flight', () async {
      final e = _Env();
      e.service.gate = Completer<void>();
      final a = e.ctrl.sync();
      final b = e.ctrl.sync(force: true);
      await Future<void>.delayed(Duration.zero);
      e.service.gate!.complete();
      await Future.wait([a, b]);
      expect(e.service.calls, 1);
      e.dispose();
    });

    test('Wi-Fi gate (D-11)', () async {
      for (final c in [
        [_mobile, false],
        [_wifi, true],
        [
          [ConnectivityResult.wifi, ConnectivityResult.mobile],
          false
        ],
      ]) {
        final e = _Env(c[0] as List<ConnectivityResult>);
        await e.ctrl.sync(force: true);
        expect(e.service.prefetch.single, c[1]);
        e.dispose();
      }
    });

    test('onResume re-reads DB then throttled sync', () async {
      final e = _Env();
      e.store.last = DateTime.now().toUtc();
      await e.ctrl.onResume();
      expect(e.st.lastSuccessAt, e.store.last);
      expect(e.service.calls, 0);
      e.dispose();
    });

    test('reportRequestFailure then successful sync clears offline', () async {
      final e = _Env();
      e.ctrl.reportRequestFailure();
      expect(e.st.offline, isTrue);
      await e.ctrl.sync();
      expect(e.st.offline, isFalse);
      e.dispose();
    });

    test('throttle never skips while offline', () async {
      final e = _Env();
      e.store.last = DateTime.now().toUtc().subtract(const Duration(minutes: 1));
      e.ctrl.reportRequestFailure();
      await e.ctrl.sync();
      expect(e.service.calls, 1);
      e.dispose();
    });

    test('request recovery', () async {
      final e = _Env();
      e.ctrl.reportRequestFailure();
      e.ctrl.reportRequestSuccess();
      expect(e.st.offline, isFalse);
      e.dispose();

      final f = _Env(_none);
      await Future<void>.delayed(Duration.zero);
      expect(f.st.noConnectivity, isTrue);
      f.ctrl.reportRequestFailure();
      f.ctrl.reportRequestSuccess();
      expect(f.st.offline, isTrue);
      f.dispose();
    });

    test('BL-1: request success never clears a failed phase', () async {
      final e = _Env();
      e.service.result =
          const SyncResult(success: false, error: 'x', networkError: true);
      await e.ctrl.sync();
      e.ctrl.reportRequestSuccess();
      expect(e.st.offline, isFalse);
      expect(e.st.phase, SyncPhase.failed);
      expect(e.st.errorMessage, isNotNull);
      e.service.result = const SyncResult(success: true);
      await e.ctrl.sync(force: true);
      expect(e.st.phase, SyncPhase.idle);
      e.dispose();
    });

    test('W1: disconnected without attempt -> idle, offline, no service call',
        () async {
      final e = _Env(_none);
      await e.ctrl.sync();
      expect(e.st.phase, SyncPhase.idle);
      expect(e.st.offline, isTrue);
      expect(e.st.noConnectivity, isTrue);
      expect(e.service.calls, 0);
      e.dispose();
    });

    test('W-1: connected current() without stream event clears flags',
        () async {
      final e = _Env(_none);
      await Future<void>.delayed(Duration.zero);
      expect(e.st.noConnectivity, isTrue);
      e.conn.value = _wifi;
      await e.ctrl.sync(force: true);
      expect(e.st.noConnectivity, isFalse);
      expect(e.service.calls, 1);
      e.dispose();

      final f = _Env(_none);
      await Future<void>.delayed(Duration.zero);
      f.conn.value = _wifi;
      await f.ctrl.onResume();
      expect(f.st.noConnectivity, isFalse);
      f.dispose();
    });

    _fake('W-1: no extra reconnect sync after read-cleared flag', (a, mk) {
      final e = mk(_none);
      e.conn.value = _wifi;
      e.ctrl.sync(force: true);
      a.flushMicrotasks();
      expect(e.service.calls, 1);
      e.conn.emit(_wifi);
      a.elapse(const Duration(seconds: 3));
      expect(e.service.calls, 1);
    });

    _fake('none applied immediately, no service call (W-2)', (a, mk) {
      final e = mk();
      e.conn.emit(_none);
      expect(e.st.offline, isTrue);
      expect(e.st.noConnectivity, isTrue);
      expect(e.service.calls, 0);
    });

    _fake('none -> wifi: one sync after debounce, even within throttle (B2)',
        (a, mk) {
      final e = mk();
      e.store.last = DateTime.now().toUtc().subtract(const Duration(minutes: 1));
      e.ctrl.refreshStatus();
      a.flushMicrotasks();
      e.conn.emit(_none);
      e.conn.emit(_wifi);
      a.elapse(const Duration(seconds: 1));
      expect(e.service.calls, 0);
      a.elapse(const Duration(seconds: 2));
      expect(e.st.noConnectivity, isFalse);
      expect(e.service.calls, 1);
    });

    _fake('wifi -> mobile: no trigger', (a, mk) {
      final e = mk();
      e.conn.emit(_mobile);
      a.elapse(const Duration(seconds: 5));
      expect(e.service.calls, 0);
    });

    _fake('B2 seeding: launched offline, only wifi event -> one sync', (a, mk) {
      final e = mk(_none);
      expect(e.st.offline, isTrue);
      expect(e.st.noConnectivity, isTrue);
      e.conn.emit(_wifi);
      a.elapse(const Duration(seconds: 3));
      expect(e.service.calls, 1);
    });

    _fake('B2 seeding negative: wifi/wifi -> no reconnect sync', (a, mk) {
      final e = mk();
      e.conn.emit(_wifi);
      a.elapse(const Duration(seconds: 3));
      expect(e.service.calls, 0);
    });

    _fake('reconnect storm and 30 s minimum interval', (a, mk) {
      final e = mk();
      e.conn.emit(_none);
      e.conn.emit(_wifi);
      e.conn.emit(_none);
      expect(e.st.offline, isTrue);
      e.conn.emit(_wifi);
      a.elapse(const Duration(seconds: 3));
      expect(e.service.calls, 1);
      // second reconnect 10 s later: throttled by the 30 s minimum
      a.elapse(const Duration(seconds: 7));
      e.conn.emit(_none);
      e.conn.emit(_wifi);
      a.elapse(const Duration(seconds: 3));
      expect(e.service.calls, 1);
      expect(e.st.noConnectivity, isFalse);
    });

    _fake('missed none event seen by onResume read, then wifi event', (a, mk) {
      final e = mk();
      e.conn.value = _none;
      e.ctrl.onResume();
      a.flushMicrotasks();
      expect(e.st.noConnectivity, isTrue);
      e.conn.emit(_wifi);
      a.elapse(const Duration(seconds: 3));
      expect(e.service.calls, 1);
      expect(e.st.noConnectivity, isFalse);
    });
  });

  group('widgets', () {
    setUpAll(() async {
      await initializeDateFormatting('fr_FR');
    });

    testWidgets('SyncTriggerHost: launch sync and resume', (tester) async {
      final fake = FakeSyncController();
      await tester.pumpWidget(ProviderScope(
        overrides: offlineTestOverrides(controller: fake),
        child: const MaterialApp(
            home: SyncTriggerHost(child: Text('ok'))),
      ));
      await tester.pump();
      expect(fake.syncCalls, [false]);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(fake.resumeCalls, 1);
    });

    testWidgets('SyncStatusBanner offline + failed: retry forces sync',
        (tester) async {
      final fake = FakeSyncController(SyncStatus(
        lastSuccessAt: DateTime.utc(2026, 1, 2, 10),
        offline: true,
        phase: SyncPhase.failed,
      ));
      await tester.pumpWidget(ProviderScope(
        overrides: offlineTestOverrides(controller: fake),
        child: const MaterialApp(home: Scaffold(body: SyncStatusBanner())),
      ));
      expect(find.textContaining('Hors ligne · données du'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pump();
      expect(fake.syncCalls, [true]);
    });

    testWidgets('offlineTestOverrides pumps a banner cleanly', (tester) async {
      await tester.pumpWidget(ProviderScope(
        overrides: offlineTestOverrides(),
        child: const MaterialApp(home: Scaffold(body: SyncStatusBanner())),
      ));
      await tester.pump();
      final c = ProviderScope.containerOf(
          tester.element(find.byType(SyncStatusBanner)));
      final fake = c.read(syncControllerProvider.notifier) as FakeSyncController;
      fake.reportRequestFailure();
      fake.reportRequestSuccess();
      expect(fake.requestFailures, 1);
      expect(fake.requestSuccesses, 1);
    });
  });
}
