import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/services/image_store.dart';
import 'package:vigiconso/services/sync_service.dart';

import 'helpers/test_database.dart';

class FakeImages extends ImageStore {
  Set<String>? retained;
  Iterable<String>? downloaded;
  int downloadCalls = 0;
  int retainCalls = 0;
  Completer<void>? gate;
  bool throwOnRetain = false;
  bool throwOnDownload = false;

  @override
  Future<int> retainOnly(Set<String> keepUrls) async {
    retainCalls++;
    if (throwOnRetain) throw Exception('retain');
    retained = keepUrls;
    return 0;
  }

  @override
  Future<void> downloadAll(Iterable<String> urls, {int concurrency = 4}) async {
    downloadCalls++;
    downloaded = urls.toSet();
    if (throwOnDownload) throw Exception('download');
    if (gate != null) await gate!.future;
  }
}

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

final _now = DateTime(2026, 12, 5, 10);

List<Map<String, dynamic>> _records() => [
      {
        'id': 1,
        'date_publication': '2026-12-01',
        'categorie_produit': 'automobiles et moyens de déplacement',
        'marque_produit': 'A',
        'liens_vers_les_images': 'https://x/1a.jpg|https://x/1b.jpg',
        'distributeurs': 'Leclerc',
        'identification_produits': ['a', 'b'],
      },
      {
        'id': 2,
        'date_publication': '2026-12-02',
        'categorie_produit': 'alimentation',
        'liens_vers_les_images': 'https://x/2a.jpg',
      },
      {'id': 3, 'date_publication': '2026-12-03', 'categorie_produit': 'autres'},
    ];

final _gtins = [
  {'id': 1, 'gtin': 200837000000},
  {'id': 1, 'gtin': 3017620422003},
  {'id': 3, 'gtin': 12},
];

void main() {
  late LocalRappelStore store;

  tearDown(() async => store.db.close());

  setUp(() {
    store = LocalRappelStore(newTestDatabase());
  });

  Future<T> withClient<T>(
    Future<T> Function() body,
    Future<http.Response> Function(http.Request) handler,
  ) =>
      http.runWithClient(body, () => MockClient(handler));

  bool isGtin(http.Request r) => r.url.path.contains('gtin-trie');

  test('sinceDate', () {
    expect(SyncService.sinceDate(DateTime(2026, 12, 5, 10)), '2026-11-05');
  });

  test('sync réussie : records, GTIN, lastSuccessAt, requêtes', () async {
    final requests = <Uri>[];
    final svc = SyncService(store, clock: () => _now, loadFavorites: () async => []);
    final res = await withClient(() => svc.sync(), (r) async {
      requests.add(r.url);
      return isGtin(r) ? _json(_gtins) : _json(_records());
    });
    expect(res.success, true);
    expect(res.recordCount, 3);
    expect(await store.count(), 3);
    expect((await store.findByGtin('200837000000')).single['id'], 1);
    expect((await store.findByGtin('12')).single['id'], 3);
    expect(await store.lastSuccessAt(), _now.toUtc());
    expect(requests.length, 2);
    for (final u in requests) {
      expect(u.path, contains('/exports/json'));
      expect(u.queryParameters['where'], 'date_publication >= "2026-11-05"');
      expect(u.toString().contains('categorie'), false);
    }
    final g = requests.firstWhere((u) => u.path.contains('gtin-trie'));
    expect(g.queryParameters['select'], 'id,gtin');
    final raw = (await store.allRaw()).firstWhere((r) => r['id'] == 1);
    expect(raw['distributeurs'], 'Leclerc');
    expect(raw['identification_produits'], ['a', 'b']);
  });

  test('second sync remplace le snapshot', () async {
    final svc = SyncService(store, clock: () => _now, loadFavorites: () async => []);
    await withClient(() => svc.sync(),
        (r) async => isGtin(r) ? _json(_gtins) : _json(_records()));
    await withClient(
        () => svc.sync(),
        (r) async => isGtin(r)
            ? _json([])
            : _json([
                {'id': 2, 'date_publication': '2026-12-02'},
                {'id': 4, 'date_publication': '2026-12-04'},
              ]));
    expect(await store.count(), 2);
    final ids = (await store.allRaw()).map((r) => r['id']).toSet();
    expect(ids, {2, 4});
  });

  group('échecs sans changement', () {
    Future<void> seed() async {
      final svc =
          SyncService(store, clock: () => _now, loadFavorites: () async => []);
      await withClient(() => svc.sync(),
          (r) async => isGtin(r) ? _json(_gtins) : _json(_records()));
    }

    Future<void> expectFailure(
      Future<http.Response> Function(http.Request) handler, {
      bool network = false,
    }) async {
      await seed();
      final before = await store.lastSuccessAt();
      final svc = SyncService(store,
          clock: () => _now.add(const Duration(days: 1)),
          loadFavorites: () async => []);
      final res = await withClient(() => svc.sync(), handler);
      expect(res.success, false);
      expect(res.networkError, network);
      expect(res.error, 'Synchronisation impossible');
      expect(await store.count(), 3);
      expect(await store.lastSuccessAt(), before);
    }

    test('500', () => expectFailure((r) async => http.Response('x', 500)));
    test(
        'SocketException',
        () => expectFailure((r) async => throw const SocketException('x'),
            network: true));
    test(
        'TimeoutException',
        () => expectFailure((r) async => throw TimeoutException('x'),
            network: true));
    test(
        'ClientException',
        () => expectFailure((r) async => throw http.ClientException('x'),
            network: true));
    test('non liste',
        () => expectFailure((r) async => _json({'results': []})));
    test('liste vide', () => expectFailure((r) async => _json([])));
    test(
        'échec gtin',
        () => expectFailure((r) async =>
            isGtin(r) ? http.Response('x', 500) : _json(_records())));
  });

  test('export gtin vide : succès', () async {
    final svc = SyncService(store, clock: () => _now, loadFavorites: () async => []);
    final res = await withClient(
        () => svc.sync(), (r) async => isGtin(r) ? _json([]) : _json(_records()));
    expect(res.success, true);
    expect(await store.count(), 3);
  });

  test('plus de 20000 lignes : échec', () async {
    final big = List.generate(20001, (i) => {'id': i + 1});
    final svc = SyncService(store, clock: () => _now, loadFavorites: () async => []);
    final res = await withClient(
        () => svc.sync(), (r) async => isGtin(r) ? _json([]) : _json(big));
    expect(res.success, false);
    expect(await store.count(), 0);
  });

  test('single-flight', () async {
    var recallRequests = 0;
    final svc = SyncService(store, clock: () => _now, loadFavorites: () async => []);
    final results = await withClient(() async {
      final a = svc.sync();
      final b = svc.sync();
      return Future.wait([a, b]);
    }, (r) async {
      if (isGtin(r)) return _json([]);
      recallRequests++;
      return _json(_records());
    });
    expect(recallRequests, 1);
    expect(identical(results[0], results[1]), true);
  });

  group('images', () {
    Future<http.Response> ok(http.Request r) async =>
        isGtin(r) ? _json([]) : _json(_records());

    final favs = [
      {
        'id': 99,
        'liens_vers_les_images': 'https://x/old1.jpg|https://x/old2.jpg',
      },
    ];

    test('retainOnly = premières images + toutes celles des favoris', () async {
      final imgs = FakeImages();
      final svc = SyncService(store,
          images: imgs, clock: () => _now, loadFavorites: () async => favs);
      await withClient(() => svc.sync(), ok);
      expect(imgs.retained, {
        'https://x/1a.jpg',
        'https://x/2a.jpg',
        'https://x/old1.jpg',
        'https://x/old2.jpg',
      });
      expect(imgs.downloadCalls, 0);
    });

    test('prefetch autorisé : downloadAll avec le même ensemble', () async {
      final imgs = FakeImages();
      final svc = SyncService(store,
          images: imgs, clock: () => _now, loadFavorites: () async => favs);
      final res = await withClient(() => svc.sync(allowImagePrefetch: true), ok);
      await res.imagePrefetch;
      expect(imgs.downloadCalls, 1);
      expect(imgs.downloaded, imgs.retained);
    });

    test('prefetch non bloquant', () async {
      final imgs = FakeImages()..gate = Completer<void>();
      final svc = SyncService(store,
          images: imgs, clock: () => _now, loadFavorites: () async => []);
      final res = await withClient(() => svc.sync(allowImagePrefetch: true), ok);
      expect(res.success, true);
      expect(await store.lastSuccessAt(), isNotNull);
      expect(res.imagePrefetch, isNotNull);
      var done = false;
      unawaited(res.imagePrefetch!.then((_) => done = true));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(done, false);

      // Deuxième sync pendant le prefetch : pas de second downloadAll.
      final res2 = await withClient(() => svc.sync(allowImagePrefetch: true), ok);
      expect(imgs.downloadCalls, 1);
      expect(identical(res2.imagePrefetch, res.imagePrefetch), true);

      imgs.gate!.complete();
      await res.imagePrefetch;
      expect(done, true);
    });

    test('downloadAll en erreur : imagePrefetch se termine', () async {
      final imgs = FakeImages()..throwOnDownload = true;
      final svc = SyncService(store,
          images: imgs, clock: () => _now, loadFavorites: () async => []);
      final res = await withClient(() => svc.sync(allowImagePrefetch: true), ok);
      await res.imagePrefetch;
      expect(res.success, true);
    });

    test('échec de sync : images intactes', () async {
      final imgs = FakeImages();
      final svc = SyncService(store,
          images: imgs, clock: () => _now, loadFavorites: () async => []);
      final res = await withClient(
          () => svc.sync(allowImagePrefetch: true),
          (r) async => http.Response('x', 500));
      expect(res.success, false);
      expect(imgs.retainCalls, 0);
      expect(imgs.downloadCalls, 0);
    });

    test('erreur du store d\'images : sync reste un succès', () async {
      final imgs = FakeImages()..throwOnRetain = true;
      final svc = SyncService(store,
          images: imgs, clock: () => _now, loadFavorites: () async => []);
      final res = await withClient(() => svc.sync(allowImagePrefetch: true), ok);
      expect(res.success, true);
    });
  });
}
