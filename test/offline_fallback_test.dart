// Repli local réseau-first (04-07) : liste, recherche, Fil, accueil, suggestions.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/app_database.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/mes_alertes_provider.dart';
import 'package:vigiconso/services/rappel_service.dart';

import 'helpers/test_database.dart';

Map<String, dynamic> rec(
  int id, {
  String date = '2026-11-25',
  String marque = 'Marque',
  String cat = 'alimentation',
  String libelle = 'Produit',
}) =>
    {
      'id': id,
      'date_publication': date,
      'marque_produit': marque,
      'categorie_produit': cat,
      'libelle': libelle,
    };

http.Client offline() => MockClient((_) async => throw Exception('offline'));

http.Client online([List<Uri>? log]) => MockClient((r) async {
      log?.add(r.url);
      return http.Response.bytes(
        utf8.encode(jsonEncode({
          'results': [rec(99, libelle: 'Reseau')],
        })),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

void main() {
  late AppDatabase db;
  late LocalRappelStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = newTestDatabase();
    store = LocalRappelStore(db);
  });
  tearDown(() => db.close());

  Future<void> seed() => store.replaceSnapshot(
        records: [
          rec(1, cat: 'alimentation', libelle: 'Pizza Nestle', marque: 'Nestle'),
          rec(2,
              cat: 'automobiles et moyens de déplacement',
              libelle: 'Pneu',
              marque: 'Michelin'),
          rec(3,
              cat: 'maison-habitat',
              libelle: 'Lampe',
              marque: 'Ikea',
              date: '2026-10-01'),
        ],
        gtinsByRecallId: const {},
        syncedAtUtc: DateTime.utc(2026, 12, 1),
      );

  Future<T> run<T>(Future<T> Function() body, http.Client Function() c) =>
      http.runWithClient(body, c);

  group('fetchRappels', () {
    test('B1 : la clause de recherche ne référence plus de champs inconnus',
        () async {
      late Uri uri;
      await run(
          () => RappelService.fetchRappels(
              categoryKey: 'all', searchQuery: 'lait'),
          () => MockClient((r) async {
                uri = r.url;
                return http.Response('{"results": []}', 200);
              }));
      final where = uri.queryParameters['where']!;
      expect(where, contains('marque_produit like'));
      expect(where, isNot(contains('libelle_produit')));
      expect(where, isNot(contains('nom_marque')));
    });

    test('en ligne : réseau d\'abord, même si le local contient des données',
        () async {
      await seed();
      final r = await run(
          () => RappelService.fetchRappels(categoryKey: 'all', local: store),
          online);
      expect(r['fromLocal'], isNot(true));
      expect((r['results'] as List).single['libelle'], 'Reseau');
    });

    test('hors ligne : catégorie depuis le local', () async {
      await seed();
      final r = await run(
          () => RappelService.fetchRappels(
              categoryKey: 'automobile', local: store),
          offline);
      expect((r['results'] as List).map((e) => e['id']), [2]);
      expect(r['fromLocal'], true);
      expect(r['fromCache'], true);
      expect(r['apiError'], true);
    });

    test('hors ligne : recherche filtrée, jamais le cache "all"', () async {
      await seed();
      SharedPreferences.setMockInitialValues({
        'cached_rappels_v4_all': jsonEncode([rec(50, libelle: 'Cache')]),
        'last_fetch_v4_all': DateTime.now().millisecondsSinceEpoch,
      });
      final r = await run(
          () => RappelService.fetchRappels(
                categoryKey: 'all',
                searchQuery: 'nestl',
                dateFrom: '2026-11-01',
                local: store,
              ),
          offline);
      expect((r['results'] as List).map((e) => e['id']), [1]);
      expect(r['fromLocal'], true);
    });

    test('filtre de date seul : requête tentée malgré un cache frais',
        () async {
      await seed();
      SharedPreferences.setMockInitialValues({
        'cached_rappels_v4_all': jsonEncode([rec(50, libelle: 'Cache')]),
        'last_fetch_v4_all': DateTime.now().millisecondsSinceEpoch,
      });
      var calls = 0;
      final r = await run(
          () => RappelService.fetchRappels(
              categoryKey: 'all', dateFrom: '2026-11-01', local: store),
          () => MockClient((_) async {
                calls++;
                throw Exception('offline');
              }));
      expect(calls, 1);
      expect((r['results'] as List).map((e) => e['id']), [1, 2]);
    });

    test('liste simple avec cache frais : pas de requête', () async {
      SharedPreferences.setMockInitialValues({
        'cached_rappels_v4_all': jsonEncode([rec(50, libelle: 'Cache')]),
        'last_fetch_v4_all': DateTime.now().millisecondsSinceEpoch,
      });
      var calls = 0;
      final r = await run(
          () => RappelService.fetchRappels(categoryKey: 'all', local: store),
          () => MockClient((_) async {
                calls++;
                return http.Response('{"results": []}', 200);
              }));
      expect(calls, 0);
      expect((r['results'] as List).single['id'], 50);
    });

    test('local vide + cache SP ancien : cache pour liste simple, erreur sinon',
        () async {
      SharedPreferences.setMockInitialValues({
        'cached_rappels_v4_all': jsonEncode([rec(50, libelle: 'Cache')]),
        'last_fetch_v4_all': 0,
      });
      final plain = await run(
          () => RappelService.fetchRappels(categoryKey: 'all', local: store),
          offline);
      expect((plain['results'] as List).single['id'], 50);
      expect(plain['apiError'], true);
      expect(plain['fromLocal'], isNot(true));

      final q = await run(
          () => RappelService.fetchRappels(
              categoryKey: 'all', searchQuery: 'x', local: store),
          offline);
      expect(q.containsKey('error'), isTrue);
    });

    test('store en échec : pas de crash', () async {
      await db.close();
      SharedPreferences.setMockInitialValues({});
      final r = await run(
          () => RappelService.fetchRappels(categoryKey: 'all', local: store),
          offline);
      expect(r.containsKey('error'), isTrue);
      db = newTestDatabase(); // pour le tearDown
    });
  });

  group('fetchSubscribedRappels', () {
    test('hors ligne avec local : local.subscribed et onSource(true)',
        () async {
      await seed();
      final src = <bool>[];
      final r = await run(
          () => RappelService.fetchSubscribedRappels(
                brands: ['Nestle'],
                categories: const [],
                local: store,
                onSource: src.add,
              ),
          offline);
      expect(r.map((e) => e['id']), [1]);
      expect(src, [true]);
    });

    test('en ligne : onSource(false)', () async {
      await seed();
      final src = <bool>[];
      await run(
          () => RappelService.fetchSubscribedRappels(
                brands: ['Nestle'],
                categories: const [],
                local: store,
                onSource: src.add,
              ),
          online);
      expect(src, [false]);
    });

    test('hors ligne sans local ou local vide : lève', () async {
      final src = <bool>[];
      expect(
          run(
              () => RappelService.fetchSubscribedRappels(
                  brands: ['Nestle'],
                  categories: const [],
                  onSource: src.add),
              offline),
          throwsException);
      await expectLater(
          run(
              () => RappelService.fetchSubscribedRappels(
                  brands: ['Nestle'],
                  categories: const [],
                  local: store,
                  onSource: src.add),
              offline),
          throwsException);
      expect(src, isEmpty);
    });
  });

  group('latest et suggestions', () {
    test('fetchLatestRappels hors ligne', () async {
      await seed();
      final withLocal = await run(
          () => RappelService.fetchLatestRappels(limit: 2, local: store),
          offline);
      expect(withLocal.map((e) => e['id']), [1, 2]);
      await expectLater(
          run(() => RappelService.fetchLatestRappels(), offline),
          throwsException);
    });

    test('fetchLatestRappels en panne, base vide : lève au lieu de []',
        () async {
      http.Client down() =>
          MockClient((_) async => http.Response('panne', 500));
      await expectLater(
          run(() => RappelService.fetchLatestRappels(local: store), offline),
          throwsException);
      await expectLater(
          run(() => RappelService.fetchLatestRappels(local: store), down),
          throwsException);
      // Une réponse vide valide reste une liste vide.
      final empty = await run(
          () => RappelService.fetchLatestRappels(local: store),
          () => MockClient((_) async => http.Response('{"results": []}', 200)));
      expect(empty, isEmpty);
    });

    test('fetchSuggestions hors ligne', () async {
      await seed();
      final r = await run(
          () => RappelService.fetchSuggestions('mic', local: store), offline);
      expect(r, ['Michelin']);
    });
  });

  group('providers (Fil)', () {
    Future<ProviderContainer> make() async {
      SharedPreferences.setMockInitialValues({
        'subscription_brands': '["Nestle"]',
      });
      await seed();
      final c = ProviderContainer(overrides: [
        localRappelStoreProvider.overrideWithValue(store),
      ]);
      addTearDown(c.dispose);
      c.listen(mesAlertesProvider, (_, __) {});
      return c;
    }

    test('hors ligne : Fil local et filFromLocalProvider true', () async {
      await run(() async {
        final c = await make();
        await c.read(alertesRappelsProvider.future);
        expect(c.read(mesAlertesProvider).value!.map((r) => r.id), [1]);
        expect(c.read(filFromLocalProvider), isTrue);
      }, offline);
    });

    test('en ligne : filFromLocalProvider false', () async {
      await run(() async {
        final c = await make();
        c.read(filFromLocalProvider.notifier).set(true);
        await c.read(alertesRappelsProvider.future);
        expect(c.read(filFromLocalProvider), isFalse);
      }, online);
    });

    test('types inchangés', () {
      final Provider<AsyncValue<List<Rappel>>> p = mesAlertesProvider;
      final FutureProvider<List<Rappel>> f = alertesRappelsProvider;
      expect(p, isNotNull);
      expect(f, isNotNull);
    });
  });
}
