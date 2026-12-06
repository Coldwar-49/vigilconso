import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/favorites_provider.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/services/favorites_enrichment.dart';
import 'package:vigiconso/services/favorites_service.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/test_database.dart';

const _full = {
  'identification_produits': 'x',
  'distributeurs': 'd',
  'sous_categorie_produit': 's',
};

Future<LocalRappelStore> _store(List<Map<String, dynamic>> r) async {
  final s = LocalRappelStore(newTestDatabase());
  await s.replaceSnapshot(
      records: r,
      gtinsByRecallId: const {},
      syncedAtUtc: DateTime.utc(2026, 12, 1));
  return s;
}

void _seed(List<Map<String, dynamic>> favs) =>
    SharedPreferences.setMockInitialValues({'favorites': jsonEncode(favs)});

http.Response _json(Object body, [int code = 200]) =>
    http.Response(jsonEncode(body), code);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FavoritesNotifier.resetEnrichmentSessionForTest();
  });

  group('isLossy', () {
    test('rules', () {
      expect(FavoritesEnrichment.isLossy({'id': 10, 'libelle': 'a'}), isTrue);
      expect(FavoritesEnrichment.isLossy({'id': '10', 'libelle': 'a'}), isTrue);
      expect(FavoritesEnrichment.isLossy({'id': 0, 'libelle': 'a'}), isFalse);
      expect(FavoritesEnrichment.isLossy({'libelle': 'a'}), isFalse);
      expect(
          FavoritesEnrichment.isLossy({
            'id': 10,
            'identification_produits': null,
            'distributeurs': null,
            'sous_categorie_produit': null,
          }),
          isFalse);
    });
  });

  group('FavoritesEnrichment.run', () {
    test('local hit: only lossy replaced, order and count kept, no HTTP',
        () async {
      final a = {'id': 10, 'libelle': 'A', 'old_only': 'keep'};
      final b = {'id': 11, 'libelle': 'B', ..._full};
      final c = {'libelle': 'Old'};
      _seed([a, b, c]);
      final store = await _store([
        {
          'id': 10,
          'libelle': 'A2',
          'marque_produit': 'M',
          'identification_produits': '301',
          'distributeurs': 'Dist',
          'sous_categorie_produit': 'S',
        }
      ]);
      var calls = 0;
      final o = await http.runWithClient(
          () => FavoritesEnrichment.run(local: store),
          () => MockClient((_) async {
                calls++;
                return _json({'results': []});
              }));
      expect(calls, 0);
      expect(o.enriched, 1);
      expect(o.complete, isTrue);
      final favs = await FavoritesService.getFavorites();
      expect(favs.length, 3);
      expect(favs[0]['marque_produit'], 'M');
      expect(favs[0]['identification_produits'], '301');
      expect(favs[0]['old_only'], 'keep');
      expect(favs[1], b);
      expect(favs[2], c);
    });

    test('null/empty fresh values never overwrite or add', () async {
      _seed([
        {'id': 10, 'libelle': 'Lait X', 'marque_produit': 'Marque'}
      ]);
      final store = await _store([
        {
          'id': 10,
          'libelle': null,
          'marque_produit': '',
          'distributeurs': [],
          'identification_produits': '3017620422003',
          'extra_map': {},
        }
      ]);
      await FavoritesEnrichment.run(local: store);
      final f = (await FavoritesService.getFavorites()).single;
      expect(f['libelle'], 'Lait X');
      expect(f['marque_produit'], 'Marque');
      expect(f['identification_produits'], '3017620422003');
      expect(f.containsKey('distributeurs'), isFalse);
      expect(f.containsKey('extra_map'), isFalse);
    });

    test('API fetch with integer-only where clause', () async {
      _seed([
        {'id': 12, 'libelle': 'L'}
      ]);
      Uri? seen;
      final o = await http.runWithClient(
          () => FavoritesEnrichment.run(),
          () => MockClient((r) async {
                seen = r.url;
                return _json({
                  'results': [
                    {'id': 12, 'libelle': 'L', 'distributeurs': 'D'}
                  ]
                });
              }));
      expect(o.enriched, 1);
      expect(o.complete, isTrue);
      expect(seen!.queryParameters['where'], 'id in (12)');
      expect((await FavoritesService.getFavorites()).single['distributeurs'],
          'D');
    });

    for (final failure in ['throw', '500']) {
      test('API failure ($failure): nothing written, incomplete', () async {
        final fav = {'id': 12, 'libelle': 'L'};
        _seed([fav]);
        final o = await http.runWithClient(
            () => FavoritesEnrichment.run(),
            () => MockClient((_) async {
                  if (failure == 'throw') throw Exception('net');
                  return _json({'results': []}, 500);
                }));
        expect(o.enriched, 0);
        expect(o.complete, isFalse);
        expect(await FavoritesService.getFavorites(), [fav]);
      });
    }

    test('record of another id ignored; absent id kept; complete', () async {
      final fav = {'id': 12, 'libelle': 'L'};
      _seed([fav]);
      final o = await http.runWithClient(
          () => FavoritesEnrichment.run(),
          () => MockClient((_) async => _json({
                'results': [
                  {'id': 99, 'libelle': 'Z', 'distributeurs': 'D'}
                ]
              })));
      expect(o.enriched, 0);
      expect(o.complete, isTrue);
      expect(await FavoritesService.getFavorites(), [fav]);
    });

    test('favorite removed during the run stays removed; added is kept',
        () async {
      _seed([
        {'id': 12, 'libelle': 'L'},
        {'id': 13, 'libelle': 'M', ..._full},
      ]);
      final gate = Completer<http.Response>();
      final fut = http.runWithClient(() => FavoritesEnrichment.run(),
          () => MockClient((_) => gate.future));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await FavoritesService.removeFavorite('12');
      await FavoritesService.addFavorite({'id': 14, 'libelle': 'N'});
      gate.complete(_json({
        'results': [
          {'id': 12, 'libelle': 'L', 'distributeurs': 'D'}
        ]
      }));
      final o = await fut;
      expect(o.enriched, 0);
      final favs = await FavoritesService.getFavorites();
      expect(favs.map((f) => f['id']), [13, 14]);
    });
  });

  group('provider trigger (W-4)', () {
    test('a-d: tick-driven, retry until complete, single in-flight', () async {
      _seed([
        {'id': 12, 'libelle': 'L'}
      ]);
      final fake = FakeSyncController();
      final container = ProviderContainer(
          overrides: offlineTestOverrides(controller: fake));
      addTearDown(container.dispose);
      var calls = 0;
      var mode = '500';
      Completer<http.Response>? gate;
      await http.runWithClient(() async {
        container.listen(favoritesProvider, (_, __) {});
        await container.read(favoritesProvider.future);
        container.read(syncControllerProvider);
        final tick = container.read(syncSuccessTickProvider.notifier);

        Future<void> settle() =>
            Future<void>.delayed(const Duration(milliseconds: 50));

        // a) startup lastSuccessAt load, no tick
        fake.setStatus(SyncStatus(lastSuccessAt: DateTime.utc(2026, 12, 1)));
        await settle();
        expect(calls, 0);

        // b) failing API: retried at each tick
        tick.bump();
        await settle();
        expect(calls, 1);
        tick.bump();
        await settle();
        expect(calls, 2);

        // c) success, then flag set
        mode = 'ok';
        tick.bump();
        await settle();
        expect(calls, 3);
        final favs = await container.read(favoritesProvider.future);
        expect(favs.single.raw['distributeurs'], 'D');
        tick.bump();
        await settle();
        expect(calls, 3);

        // d) in-flight guard
        FavoritesNotifier.resetEnrichmentSessionForTest();
        mode = 'gate';
        gate = Completer<http.Response>();
        tick.bump();
        tick.bump();
        await settle();
        expect(calls, 4);
        gate!.complete(_json({'results': []}));
        await settle();
      }, () => MockClient((_) async {
            calls++;
            if (mode == '500') return _json({}, 500);
            if (mode == 'gate') return gate!.future;
            return _json({
              'results': [
                {'id': 12, 'libelle': 'L', 'distributeurs': 'D'}
              ]
            });
          }));
    });
  });
}
