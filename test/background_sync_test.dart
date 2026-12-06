import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/services/background_sync.dart';
import 'package:vigiconso/services/background_sync_runner.dart';
import 'package:vigiconso/services/image_store.dart';
import 'package:vigiconso/services/widget_payload.dart';

import 'helpers/test_database.dart';

class FakeImages extends ImageStore {
  int downloadCalls = 0;
  Completer<void>? gate;

  @override
  Future<int> retainOnly(Set<String> keepUrls) async => 0;

  @override
  Future<void> downloadAll(Iterable<String> urls, {int concurrency = 4}) async {
    downloadCalls++;
    if (gate != null) await gate!.future;
  }
}

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

http.Response _ok(http.Request r) {
  if (r.url.path.contains('gtin-trie')) {
    return _json([
      {'id': 1, 'gtin': 3017620422003},
    ]);
  }
  return _json([
    {
      'id': 1,
      'date_publication': '2026-12-01',
      'categorie_produit': 'alimentation',
      'liens_vers_les_images': 'https://x/1a.jpg',
    },
    {'id': 2, 'date_publication': '2026-12-02', 'categorie_produit': 'autres'},
  ]);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<T> withClient<T>(
          Future<T> Function() body, http.Response Function(http.Request) h) =>
      http.runWithClient(body, () => MockClient((r) async => h(r)));

  test('mobile : pas de prefetch, base remplie puis fermée', () async {
    final db = newTestDatabase();
    final images = FakeImages();
    final ok = await withClient(
      () => runBackgroundSync(
        db: db,
        images: images,
        connectivity: () async => [ConnectivityResult.mobile],
      ),
      _ok,
    );
    expect(ok, isTrue);
    expect(images.downloadCalls, 0);
    await expectLater(LocalRappelStore(db).count(), throwsA(anything));
  });

  test('wifi : attend la fin du prefetch', () async {
    final db = newTestDatabase();
    final images = FakeImages()..gate = Completer<void>();
    var done = false;
    final f = withClient(
      () => runBackgroundSync(
        db: db,
        images: images,
        connectivity: () async => [ConnectivityResult.wifi],
      ),
      _ok,
    ).then((v) {
      done = true;
      return v;
    });
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(images.downloadCalls, 1);
    expect(done, isFalse);
    images.gate!.complete();
    expect(await f, isTrue);
  });

  test('échec export : retourne false', () async {
    final db = newTestDatabase();
    final ok = await withClient(
      () => runBackgroundSync(
        db: db,
        images: FakeImages(),
        connectivity: () async => [ConnectivityResult.wifi],
      ),
      (r) => _json({'x': 1}, 500),
    );
    expect(ok, isFalse);
  });

  test('refresher appelé avant fermeture de la base ; échec -> false',
      () async {
    final db = newTestDatabase();
    var calls = 0;
    var countBeforeClose = -1;
    final ok = await withClient(
      () => runBackgroundSync(
        db: db,
        images: FakeImages(),
        connectivity: () async => [ConnectivityResult.mobile],
        widgetRefresher: (store) async {
          calls++;
          countBeforeClose = await store.count();
          throw StateError('boom');
        },
      ),
      _ok,
    );
    expect(ok, isFalse);
    expect(calls, 1);
    expect(countBeforeClose, 2);
  });

  test('refresher réel sans initialisation de la locale : true', () async {
    final db = newTestDatabase();
    Map<String, String>? captured;
    final ok = await withClient(
      () => runBackgroundSync(
        db: db,
        images: FakeImages(),
        connectivity: () async => [ConnectivityResult.mobile],
        widgetRefresher: (store) async {
          final p = await WidgetPayload.build(store);
          captured = p.toPrefs();
        },
      ),
      _ok,
    );
    expect(ok, isTrue);
    expect(captured!['date_pub'], isNotEmpty);
    expect(captured!['rappel_id'], isNotEmpty);
  });

  test('refresher non appelé si la synchro échoue', () async {
    var calls = 0;
    final ok = await withClient(
      () => runBackgroundSync(
        db: newTestDatabase(),
        images: FakeImages(),
        connectivity: () async => [ConnectivityResult.wifi],
        widgetRefresher: (_) async => calls++,
      ),
      (r) => _json({'x': 1}, 500),
    );
    expect(ok, isFalse);
    expect(calls, 0);
  });

  test('register sans effet sur hôte de test', () async {
    await BackgroundSync.register();
  });

  test('sources sans onesignal ni notification (D-12)', () {
    for (final f in [
      'lib/services/background_sync_mobile.dart',
      'lib/services/background_sync_runner.dart',
    ]) {
      final s = File(f).readAsStringSync().toLowerCase();
      expect(s.contains('onesignal'), isFalse, reason: f);
      expect(s.contains('notification'), isFalse, reason: f);
    }
  });
}
