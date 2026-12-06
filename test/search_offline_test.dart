// Recherche hors ligne (D-05) : DB locale, mention des 30 jours, indicateurs.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/screens/search_screen.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/offline_image.dart';
import 'package:vigiconso/widgets/sync_status_banner.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/test_database.dart';

String _day(int ago) {
  final d = DateTime.now().subtract(Duration(days: ago));
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

Map<String, dynamic> _rec(int id, String libelle, String marque, String date,
        [String? images]) =>
    {
      'id': id,
      'date_publication': date,
      'marque_produit': marque,
      'categorie_produit': 'alimentation',
      'libelle': libelle,
      if (images != null) 'liens_vers_les_images': images,
    };

Future<LocalRappelStore> _seeded() async {
  final s = LocalRappelStore(newTestDatabase());
  await s.replaceSnapshot(
    records: [
      _rec(1, 'Lait Nestlé', 'Nestlé', _day(2), 'https://img.test/a.jpg'),
      _rec(2, 'Vélo X', 'Decathlon', _day(20)),
    ],
    gtinsByRecallId: const {},
    syncedAtUtc: DateTime.utc(2026, 12, 1),
  );
  return s;
}

final _offlineStatus =
    SyncStatus(lastSuccessAt: DateTime.utc(2026, 12, 1), offline: true);

http.Client _offlineClient() =>
    MockClient((_) async => throw http.ClientException('offline'));

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pump(WidgetTester t, List overrides) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      overrides: overrides.cast(),
      child: const MaterialApp(home: SearchScreen()),
    ));
    await t.pump();
  }

  Future<void> search(WidgetTester t, String q) async {
    await t.enterText(find.byType(TextField), q);
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 100));
  }

  Future<void> drain(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  }

  testWidgets('hors ligne : résultats locaux et mention des 30 jours',
      (t) async {
    final c = FakeSyncController(_offlineStatus);
    final store = await _seeded();
    await http.runWithClient(() async {
      await pump(t, offlineTestOverrides(store: store, controller: c));
      await search(t, 'lait');
      expect(find.text('Lait Nestlé'), findsOneWidget);
      expect(find.text('Vélo X'), findsNothing);
      expect(find.text(kOfflineLimitText), findsOneWidget);
      expect(c.requestFailures, 1);
      expect(c.requestSuccesses, 0);
      expect(find.byType(SyncStatusBanner), findsOneWidget);
      await drain(t);
    }, _offlineClient);
  });

  testWidgets('hors ligne : filtre de date seul, résultats locaux + mention',
      (t) async {
    final c = FakeSyncController(_offlineStatus);
    final store = await _seeded();
    await http.runWithClient(() async {
      await pump(t, offlineTestOverrides(store: store, controller: c));
      await t.tap(find.byIcon(Icons.tune));
      await t.pumpAndSettle();
      await t.tap(find.text('7 jours'));
      await t.pump();
      await t.tap(find.text('Appliquer les filtres'));
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Lait Nestlé'), findsOneWidget);
      expect(find.text('Vélo X'), findsNothing);
      expect(find.text(kOfflineLimitText), findsOneWidget);
      await drain(t);
    }, _offlineClient);
  });

  testWidgets('B4 : hors ligne sans résultat local, état neutre', (t) async {
    final c = FakeSyncController(_offlineStatus);
    final store = await _seeded();
    await http.runWithClient(() async {
      await pump(t, offlineTestOverrides(store: store, controller: c));
      await search(t, 'zzz');
      expect(
          find.textContaining(
              'Seuls les rappels des 30 derniers jours sont disponibles hors ligne'),
          findsOneWidget);
      expect(find.textContaining('Aucun rappel ne correspond'), findsNothing);
      await drain(t);
    }, _offlineClient);
  });

  testWidgets('B4 : filtre seul hors ligne sans résultat, état neutre',
      (t) async {
    final c = FakeSyncController(_offlineStatus);
    // 20 jours > filtre de 7 jours : aucun résultat local
    final store = LocalRappelStore(newTestDatabase());
    await store.replaceSnapshot(
      records: [_rec(2, 'Vélo X', 'Decathlon', _day(20))],
      gtinsByRecallId: const {},
      syncedAtUtc: DateTime.utc(2026, 12, 1),
    );
    await http.runWithClient(() async {
      await pump(t, offlineTestOverrides(store: store, controller: c));
      await t.tap(find.byIcon(Icons.tune));
      await t.pumpAndSettle();
      await t.tap(find.text('7 jours'));
      await t.pump();
      await t.tap(find.text('Appliquer les filtres'));
      await t.pumpAndSettle();
      expect(
          find.textContaining(
              'Seuls les rappels des 30 derniers jours sont disponibles hors ligne'),
          findsOneWidget);
      expect(find.textContaining('Aucun rappel ne correspond'), findsNothing);
      await drain(t);
    }, _offlineClient);
  });

  testWidgets('en ligne : réseau, pas de mention, reportRequestSuccess',
      (t) async {
    final c = FakeSyncController(SyncStatus(lastSuccessAt: DateTime.utc(2026, 12, 1)));
    await http.runWithClient(() async {
      await pump(t, offlineTestOverrides(controller: c));
      await search(t, 'lait');
      expect(find.text('Lait Réseau'), findsOneWidget);
      expect(find.textContaining('30 derniers jours'), findsNothing);
      expect(c.requestSuccesses, 1);
      expect(c.requestFailures, 0);
      expect(find.textContaining('Mis à jour'), findsOneWidget);
      await drain(t);
    }, () => MockClient((_) async => http.Response(
        '{"results": [{"id": 5, "date_publication": "2026-11-20", "libelle": "Lait Réseau", "categorie_produit": "alimentation"}]}',
        200)));
  });

  testWidgets('en ligne sans résultat : état existant inchangé', (t) async {
    final c = FakeSyncController(SyncStatus(lastSuccessAt: DateTime.utc(2026, 12, 1)));
    await http.runWithClient(() async {
      await pump(t, offlineTestOverrides(controller: c));
      await search(t, 'zzz');
      expect(find.text('Aucun résultat'), findsOneWidget);
      expect(find.textContaining('30 derniers jours'), findsNothing);
      await drain(t);
    }, () => MockClient((_) async => http.Response('{"results": []}', 200)));
  });

  testWidgets('cache SP frais hors ligne sans match : neutre, sans succès',
      (t) async {
    final c = FakeSyncController(_offlineStatus);
    SharedPreferences.setMockInitialValues({
      'cached_rappels_v4_all':
          '[{"id": 1, "libelle": "Autre", "date_publication": "2026-11-20"}]',
      'last_fetch_v4_all': DateTime.now().millisecondsSinceEpoch,
    });
    await http.runWithClient(() async {
      await pump(t, offlineTestOverrides(controller: c));
      // Filtre marque seul : requête simple servie par le cache SP frais
      await t.tap(find.byIcon(Icons.tune));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, 'zzz');
      await t.pump();
      await t.tap(find.text('Appliquer les filtres'));
      await t.pumpAndSettle();
      expect(find.textContaining('Les données hors ligne sont incomplètes'),
          findsOneWidget);
      expect(find.textContaining('Aucun rappel ne correspond'), findsNothing);
      expect(find.textContaining('30 derniers jours'), findsNothing);
      expect(c.requestSuccesses, 0);
      await drain(t);
    }, _offlineClient);
  });

  testWidgets('suggestions locales hors ligne', (t) async {
    final store = await _seeded();
    await http.runWithClient(() async {
      await pump(t,
          offlineTestOverrides(store: store, initial: _offlineStatus));
      await t.enterText(find.byType(TextField), 'nes');
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Nestlé'), findsOneWidget);
      await drain(t);
    }, _offlineClient);
  });

  testWidgets('les vignettes utilisent OfflineImage', (t) async {
    final store = await _seeded();
    await http.runWithClient(() async {
      await pump(t,
          offlineTestOverrides(store: store, initial: _offlineStatus));
      await search(t, 'lait');
      expect(find.byType(OfflineImage), findsOneWidget);
      await drain(t);
    }, _offlineClient);
  });
}
