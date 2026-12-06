import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/services/rappel_service.dart';

const _twoRecords =
    '{"results":[{"id":1,"date_publication":"2026-12-03","libelle":"A"},'
    '{"id":2,"date_publication":"2026-12-05","libelle":"B"}]}';

Future<Map<String, dynamic>> _fetch(
  http.Client Function() client, {
  String searchQuery = '',
  bool forceRefresh = false,
}) {
  return http.runWithClient(
    () => RappelService.fetchRappels(
      categoryKey: 'all',
      searchQuery: searchQuery,
      forceRefresh: forceRefresh,
    ),
    client,
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('erreurs HTTP/JSON', () {
    test('500 sans cache -> Erreur API: 500', () async {
      final r = await _fetch(() => MockClient((_) async => http.Response('boom', 500)));
      expect(r['error'], 'Erreur API: 500');
      expect(r.containsKey('results'), isFalse);
    });

    test('404 sans cache -> Erreur API: 404', () async {
      final r = await _fetch(() => MockClient((_) async => http.Response('nope', 404)));
      expect(r['error'], 'Erreur API: 404');
    });

    test('200 avec corps non JSON -> Erreur réseau', () async {
      final r = await _fetch(
          () => MockClient((_) async => http.Response('pas du json', 200)));
      expect(r['error'], startsWith('Erreur réseau:'));
    });

    test('exception réseau -> Erreur réseau', () async {
      final r = await _fetch(() => MockClient(
          (_) async => throw http.ClientException('hors ligne')));
      expect(r['error'], startsWith('Erreur réseau:'));
    });
  });

  group('cache SharedPreferences', () {
    test('succès : tri décroissant et cache écrit', () async {
      final r = await _fetch(
          () => MockClient((_) async => http.Response(_twoRecords, 200)));
      expect(r['fromCache'], isFalse);
      final results = r['results'] as List;
      expect(results.map((e) => e['libelle']).toList(), ['B', 'A']);

      final prefs = await SharedPreferences.getInstance();
      final cached = jsonDecode(prefs.getString('cached_rappels_v4_all')!) as List;
      expect(cached.length, 2);
      expect(prefs.getInt('last_fetch_v4_all'), greaterThan(0));
    });

    test('seconde lecture depuis le cache, forceRefresh relance le réseau',
        () async {
      var calls = 0;
      http.Client client() => MockClient((_) async {
            calls++;
            return http.Response(_twoRecords, 200);
          });
      await _fetch(client);
      expect(calls, 1);
      final second = await _fetch(client);
      expect(second['fromCache'], isTrue);
      expect(calls, 1);
      final forced = await _fetch(client, forceRefresh: true);
      expect(forced['fromCache'], isFalse);
      expect(calls, 2);
    });

    test('erreur HTTP avec ancien cache -> repli apiError', () async {
      SharedPreferences.setMockInitialValues({
        'cached_rappels_v4_all': jsonEncode([
          {'id': 9, 'libelle': 'Ancien', 'date_publication': '2025-01-01'}
        ]),
        'last_fetch_v4_all': 0,
      });
      final r = await _fetch(() => MockClient((_) async => http.Response('x', 500)));
      expect(r['fromCache'], isTrue);
      expect(r['apiError'], isTrue);
      expect((r['results'] as List), isNotEmpty);
    });

    test('recherche : pas de mise en cache', () async {
      await _fetch(
          () => MockClient((_) async => http.Response(_twoRecords, 200)),
          searchQuery: 'x');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('cached_rappels_v4_all'), isFalse);
    });
  });

  group('RappelService.parseDate', () {
    test('ISO', () {
      expect(RappelService.parseDate('2026-12-03'), DateTime(2026, 12, 3));
    });
    test('dd/MM/yyyy', () {
      expect(RappelService.parseDate('03/12/2026'), DateTime(2026, 12, 3));
    });
    test('chaîne vide -> null', () {
      expect(RappelService.parseDate(''), isNull);
    });
    test('valeur invalide -> null', () {
      expect(RappelService.parseDate('abc'), isNull);
    });
    test('deux segments -> null', () {
      expect(RappelService.parseDate('1/2'), isNull);
    });
    test('31/13/2026 : comportement actuel', () {
      // Comportement actuel : DateTime normalise le mois 13.
      expect(RappelService.parseDate('31/13/2026'), DateTime(2026, 13, 31));
    });
  });
}
