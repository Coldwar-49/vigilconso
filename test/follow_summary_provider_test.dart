// Tests du résumé « Mes alertes suivies » (HOME-04, D-08, D-09).
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/follow_summary_provider.dart';
import 'package:vigiconso/providers/mes_alertes_provider.dart';
import 'package:vigiconso/services/read_status_service.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/subscription_seed.dart';
import 'helpers/test_database.dart';

Map<String, dynamic> _rec(int id, String marque) => {
      'id': id,
      'libelle': 'Produit $id',
      'marque_produit': marque,
      'categorie_produit': 'alimentation',
      'date_publication': '2026-11-01',
    };

http.Response _ok(List<Map<String, dynamic>> results) => http.Response(
      jsonEncode({'results': results}),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

String _where(http.Request r) => r.url.queryParameters['where']!;

/// Exécute [body] avec un réseau simulé et un conteneur dont le résumé est écouté.
Future<void> _run(
  Future<http.Response> Function(http.Request) handler,
  Future<void> Function(ProviderContainer container) body, {
  List<Map<String, dynamic>> localRecords = const [],
}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final store = LocalRappelStore(db);
  if (localRecords.isNotEmpty) {
    await store.replaceSnapshot(
      records: localRecords,
      gtinsByRecallId: const {},
      syncedAtUtc: DateTime.utc(2026, 12, 1),
    );
  }
  await http.runWithClient(() async {
    final container =
        ProviderContainer(overrides: offlineTestOverrides(store: store));
    addTearDown(container.dispose);
    container.listen(followSummaryProvider, (_, __) {});
    await body(container);
  }, () => MockClient(handler));
}

/// Attend que le résumé vérifie [ready] (échec après 2 s).
Future<FollowSummary> _waitFor(
  ProviderContainer c, [
  bool Function(FollowSummary)? ready,
]) async {
  for (var i = 0; i < 200; i++) {
    final s = c.read(followSummaryProvider).value;
    if (s != null &&
        !s.lines.any((l) => l.loading) &&
        (ready == null || ready(s))) {
      return s;
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('Résumé non prêt');
}

FollowSummaryLine _line(
  String value,
  int order, {
  bool isBrand = true,
  int? unread,
  bool loading = false,
}) =>
    FollowSummaryLine(
      follow: (isBrand: isBrand, value: value),
      label: value,
      order: order,
      unread: unread,
      loading: loading,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void seed({
    List<String> brands = const [],
    List<String> categories = const [],
  }) =>
      SharedPreferences.setMockInitialValues(
          subscriptionPrefs(brands: brands, categories: categories));

  setUp(() => ReadStatusService.revision.value = 0);

  test('une requête par suivi', () async {
    seed(brands: ['Danone'], categories: ['alimentation']);
    final wheres = <String>[];
    await _run((r) async {
      wheres.add(_where(r));
      return _ok([]);
    }, (c) async {
      await _waitFor(c);
      expect(wheres, hasLength(2));
      final brand = wheres
          .singleWhere((w) => w.contains('search(marque_produit,"Danone")'));
      expect(brand, isNot(contains('categorie_produit')));
      final category =
          wheres.singleWhere((w) => w.contains('categorie_produit='));
      expect(category, isNot(contains('search(')));
    });
  });

  test('une grosse catégorie n\'évince pas la marque', () async {
    seed(brands: ['Danone'], categories: ['alimentation']);
    await _run((r) async {
      return _where(r).contains('search(')
          ? _ok([_rec(1, 'Danone'), _rec(2, 'Danone')])
          : _ok([for (var i = 100; i < 200; i++) _rec(i, 'Autre')]);
    }, (c) async {
      final s = await _waitFor(c);
      expect(s.lines.singleWhere((l) => l.follow.isBrand).unread, 2);
      expect(s.lines.singleWhere((l) => !l.follow.isBrand).unread, 100);
    });
  });

  test('erreur : compte inconnu et aucun réessai', () async {
    seed(brands: ['Danone']);
    var requests = 0;
    await _run((r) async {
      requests++;
      return http.Response('', 500);
    }, (c) async {
      final s = await _waitFor(c);
      expect(s.lines.single.error, isTrue);
      expect(s.lines.single.unread, isNull);
      expect(s.anyUnavailable, isTrue);
      expect(s.anyStale, isFalse);
      await Future<void>.delayed(const Duration(seconds: 1));
      expect(requests, 1);
    });
  });

  test('rechargement en échec : compte conservé et signalé', () async {
    seed(brands: ['Danone']);
    var down = false;
    await _run((r) async {
      return down ? http.Response('', 500) : _ok([_rec(1, 'Danone')]);
    }, (c) async {
      final before = await _waitFor(c);
      expect(before.lines.single.error, isFalse);
      down = true;
      c.invalidate(followRappelsProvider);
      final after = await _waitFor(c, (s) => s.lines.single.error);
      expect(after.lines.single.unread, 1);
      expect(after.anyStale, isTrue);
      expect(after.anyUnavailable, isFalse);
    });
  });

  test('hors ligne : repli sur la base locale', () async {
    seed(brands: ['Danone']);
    await _run(
      (r) async => throw http.ClientException('hors ligne'),
      (c) async {
        final s = await _waitFor(c);
        const follow = (isBrand: true, value: 'Danone');
        expect(c.read(followRappelsProvider(follow)).value?.fromLocal, isTrue);
        expect(s.lines.single.unread, 1);
        expect(s.anyFromLocal, isTrue);
      },
      localRecords: [_rec(1, 'Danone')],
    );
  });

  test('les suivis ne pilotent pas le bandeau du Fil', () async {
    seed(brands: ['Danone', 'Absente']);
    await _run(
      (r) async => _where(r).contains('Danone')
          ? throw http.ClientException('hors ligne')
          : http.Response('', 500),
      (c) async {
        var changes = 0;
        c.listen(filFromLocalProvider, (_, __) => changes++);
        await _waitFor(c);
        expect(c.read(filFromLocalProvider), isFalse);
        expect(changes, 0);
      },
      localRecords: [_rec(1, 'Danone')],
    );
  });

  test('le compte diminue après lecture', () async {
    seed(brands: ['Danone']);
    await _run(
      (r) async => _ok([_rec(1, 'Danone'), _rec(2, 'Danone')]),
      (c) async {
        final s = await _waitFor(c);
        expect(s.lines.single.unread, 2);
        final rappel = Rappel.fromJson(_rec(1, 'Danone'));
        await ReadStatusService.markAsRead(
            ReadStatusService.getRappelId(rappel.toJson()));
        final after = await _waitFor(c, (s) => s.lines.single.unread != 2);
        expect(after.lines.single.unread, 1);
      },
    );
  });

  test('même filtre que le Fil (sensible aux accents)', () async {
    seed(brands: ['Nestle']);
    await _run(
      (r) async => _ok([_rec(1, 'Nestlé'), _rec(2, 'Nestle')]),
      (c) async {
        final s = await _waitFor(c);
        expect(s.lines.single.unread, 1);
      },
    );
  });

  test('sortFollowLines : non-lus, marque avant catégorie, inconnus en dernier',
      () {
    List<String> values(List<FollowSummaryLine> lines) =>
        sortFollowLines(lines).map((l) => l.follow.value).toList();

    expect(
      values([
        _line('A', 0, unread: 2),
        _line('C', 1, unread: 0),
        _line('D', 2),
        _line('B', 3, isBrand: false, unread: 5),
      ]),
      ['B', 'A', 'C', 'D'],
    );
    expect(
      values([
        _line('cat', 0, isBrand: false, unread: 1),
        _line('m2', 2, unread: 1),
        _line('m1', 1, unread: 1),
      ]),
      ['m1', 'm2', 'cat'],
    );
    expect(
      values([
        _line('cat', 1, isBrand: false, unread: 9),
        _line('m', 0, loading: true),
      ]),
      ['m', 'cat'],
    );
  });

  test('chargement des abonnements puis résumé vide sans suivi', () async {
    seed();
    var requests = 0;
    await _run((r) async {
      requests++;
      return _ok([]);
    }, (c) async {
      expect(c.read(followSummaryProvider), isA<AsyncLoading<FollowSummary>>());
      final s = await _waitFor(c);
      expect(c.read(followSummaryProvider), isA<AsyncData<FollowSummary>>());
      expect(s.isEmpty, isTrue);
      expect(requests, 0);
    });
  });
}
