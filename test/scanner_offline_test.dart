// Phase 4 (D-07 / B2) : le scanner ne doit jamais annoncer "aucun rappel"
// sans confirmation en ligne.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vigiconso/data/app_database.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/services/scan_lookup_service.dart';
import 'package:vigiconso/widgets/scan_result_view.dart';
import 'helpers/test_database.dart';

class _ThrowingStore extends LocalRappelStore {
  _ThrowingStore(super.db);
  @override
  Future<List<Map<String, dynamic>>> findByGtin(String g) =>
      throw Exception('boom');
}

void main() {
  late AppDatabase db;
  late LocalRappelStore store;

  setUp(() {
    db = newTestDatabase();
    store = LocalRappelStore(db);
  });
  tearDown(() => db.close());

  Future<void> seedLocal() => store.replaceSnapshot(
        records: [
          {
            'id': 1,
            'libelle': 'Pizza',
            'marque_produit': 'Nestle',
            'date_publication': '2026-12-01',
          }
        ],
        gtinsByRecallId: {
          1: {'200837000000'}
        },
        syncedAtUtc: DateTime.utc(2026, 12, 1),
      );

  Future<ScanLookupResult> run(
    String code,
    http.Client Function() client, {
    LocalRappelStore? local,
  }) =>
      http.runWithClient(
          () => ScanLookupService(local).lookup(code), client);

  const hit = '{"results":[{"libelle":"X","marque_produit":"M"}],'
      '"total_count":1}';

  test('B2 : zéros de tête retirés dans la requête', () async {
    late Uri uri;
    final r = await run('0200837000000', () => MockClient((req) async {
          uri = req.url;
          return http.Response(hit, 200);
        }), local: store);
    expect(uri.queryParameters['where'], 'gtin="200837000000"');
    expect(r.outcome, ScanOutcome.recalled);
    expect(r.gtin, '200837000000');
  });

  test('contenu non numérique : invalid sans requête', () async {
    var called = false;
    final r = await run('https://example.com/x', () => MockClient((_) async {
          called = true;
          return http.Response('{}', 200);
        }), local: store);
    expect(r.outcome, ScanOutcome.invalid);
    expect(called, isFalse);
  });

  test('200 vide sans match local : clear', () async {
    final r = await run(
        '0200837000000',
        () => MockClient(
            (_) async => http.Response('{"results":[]}', 200)),
        local: store);
    expect(r.outcome, ScanOutcome.clear);
  });

  test('200 vide mais match local : recalled', () async {
    await seedLocal();
    final r = await run(
        '0200837000000',
        () => MockClient(
            (_) async => http.Response('{"results":[]}', 200)),
        local: store);
    expect(r.outcome, ScanOutcome.recalled);
    expect(r.fromLocal, isTrue);
  });

  test('hors ligne avec match local : recalled fromLocal (D-07)', () async {
    await seedLocal();
    final r = await run('0200837000000',
        () => MockClient((_) async => throw http.ClientException('offline')),
        local: store);
    expect(r.outcome, ScanOutcome.recalled);
    expect(r.fromLocal, isTrue);
  });

  test('hors ligne sans match : incomplete, jamais clear', () async {
    final r = await run('0200837000000',
        () => MockClient((_) async => throw http.ClientException('offline')),
        local: store);
    expect(r.outcome, ScanOutcome.incomplete);
  });

  test('hors ligne, store null ou en erreur : incomplete', () async {
    http.Client offline() =>
        MockClient((_) async => throw http.ClientException('offline'));
    expect((await run('0200837000000', offline)).outcome,
        ScanOutcome.incomplete);
    expect(
        (await run('0200837000000', offline, local: _ThrowingStore(db)))
            .outcome,
        ScanOutcome.incomplete);
  });

  test('HTTP 500 sans match local : incomplete', () async {
    final r = await run('0200837000000',
        () => MockClient((_) async => http.Response('', 500)),
        local: store);
    expect(r.outcome, ScanOutcome.incomplete);
  });

  test('200 au corps illisible : error, jamais clear', () async {
    final r = await run('0200837000000',
        () => MockClient((_) async => http.Response('pas du json', 200)),
        local: store);
    expect(r.outcome, ScanOutcome.error);
  });

  group('ScanResultView', () {
    Future<void> pump(WidgetTester t, ScanLookupResult r) => t.pumpWidget(
        MaterialApp(home: Scaffold(body: SingleChildScrollView(child: ScanResultView(result: r)))));

    void expectNoClear() {
      expect(find.textContaining('Aucun rappel'), findsNothing);
      expect(find.textContaining('✅'), findsNothing);
    }

    testWidgets('incomplete', (t) async {
      await pump(t, const ScanLookupResult(ScanOutcome.incomplete));
      expect(find.text('Vérification incomplète hors ligne'), findsOneWidget);
      expect(find.textContaining('plus de 30 jours'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off), findsOneWidget);
      expectNoClear();
    });

    testWidgets('recalled local avec NB', (t) async {
      await pump(
          t,
          const ScanLookupResult(ScanOutcome.recalled,
              recalls: [
                {'libelle': 'Pizza', 'marque_produit': 'Nestle'}
              ],
              gtin: '123',
              totalCount: 8,
              fromLocal: true));
      expect(find.textContaining('ATTENTION: Produit rappelé!'),
          findsOneWidget);
      expect(find.textContaining('Pizza'), findsOneWidget);
      expect(find.textContaining('(données hors ligne)'), findsOneWidget);
      expect(find.textContaining('3 autres rappels'), findsOneWidget);
    });

    testWidgets('clear', (t) async {
      await pump(t, const ScanLookupResult(ScanOutcome.clear, gtin: '123'));
      expect(
          find.text(
              '✅ Aucun rappel trouvé pour ce produit (code-barres: 123)'),
          findsOneWidget);
    });

    testWidgets('invalid', (t) async {
      await pump(t, const ScanLookupResult(ScanOutcome.invalid));
      expect(find.textContaining('code-barres produit (EAN)'),
          findsOneWidget);
      expectNoClear();
    });

    testWidgets('error', (t) async {
      await pump(t, const ScanLookupResult(ScanOutcome.error));
      expect(find.textContaining('Vérification impossible pour le moment'),
          findsOneWidget);
      expectNoClear();
    });
  });
}
