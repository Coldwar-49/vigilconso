// Accueil : lecture DB d'abord, bandeau de sync, sync forcée, compteur Point 3.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/screens/home_screen.dart';
import 'package:vigiconso/services/alerts_notifier.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/test_database.dart';

Map<String, dynamic> rec(int id, String date, [String libelle = 'Produit']) => {
      'id': id,
      'date_publication': date,
      'marque_produit': 'Marque$id',
      'categorie_produit': 'alimentation',
      'libelle': libelle,
    };

Future<LocalRappelStore> seeded(List<Map<String, dynamic>> r) async {
  final s = LocalRappelStore(newTestDatabase());
  await s.replaceSnapshot(
      records: r, gtinsByRecallId: const {}, syncedAtUtc: DateTime.utc(2026, 12, 1));
  return s;
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    newAlertsNotifier.value = 0;
  });

  Future<void> pumpHome(WidgetTester t, List overrides) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      overrides: overrides.cast(),
      child: const MaterialApp(home: HomeScreen()),
    ));
    await t.pump(const Duration(milliseconds: 200));
  }

  Future<void> drain(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  }

  testWidgets('DB d\'abord sans attendre le réseau', (t) async {
    final store = await seeded(
        [for (var i = 1; i <= 6; i++) rec(i, '2026-11-2$i', 'Libelle$i')]);
    final pending = Completer<http.Response>();
    await http.runWithClient(() async {
      await pumpHome(t, offlineTestOverrides(store: store));
      expect(find.textContaining('Libelle6'), findsWidgets);
      await drain(t);
    }, () => MockClient((_) => pending.future));
  });

  testWidgets('repli API quand la DB est vide', (t) async {
    await http.runWithClient(() async {
      await pumpHome(t, offlineTestOverrides());
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
      await drain(t);
    }, () => MockClient((_) async => http.Response(
        '{"results": [{"id": 9, "date_publication": "2026-11-20", "libelle": "ApiLibelle", "categorie_produit": "alimentation"}]}',
        200)));
  });

  testWidgets('recharge depuis la DB après une sync réussie ; compteur conservé',
      (t) async {
    final store = await seeded([rec(1, '2026-11-10', 'Ancien')]);
    final c = FakeSyncController();
    await http.runWithClient(() async {
      await pumpHome(t, offlineTestOverrides(store: store, controller: c));
      expect(find.text('Ancien'), findsOneWidget);
      expect(newAlertsNotifier.value, 1);
      await store.replaceSnapshot(
          records: [
            rec(1, '2026-11-10', 'Ancien'),
            rec(2, '2026-11-11', 'Nouveau libellé'),
          ],
          gtinsByRecallId: const {},
          syncedAtUtc: DateTime.utc(2026, 12, 2));
      c.setStatus(SyncStatus(lastSuccessAt: DateTime.utc(2026, 12, 2)));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Nouveau libellé'), findsOneWidget);
      expect(newAlertsNotifier.value, 2);
      await drain(t);
    }, () => MockClient((_) async => http.Response('{"results": []}', 200)));
  });

  testWidgets('bandeau hors ligne et pull-to-refresh forcent la sync', (t) async {
    final store = await seeded([rec(1, '2026-11-10')]);
    final c = FakeSyncController(SyncStatus(
        offline: true,
        noConnectivity: true,
        lastSuccessAt: DateTime.utc(2026, 12, 1)));
    await http.runWithClient(() async {
      await pumpHome(t, offlineTestOverrides(store: store, controller: c));
      expect(find.textContaining('Hors ligne · données du'), findsOneWidget);
      await t.fling(find.byType(CustomScrollView).first,
          const Offset(0, 400), 1000);
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(seconds: 1));
      expect(c.syncCalls, contains(true));
      await drain(t);
    }, () => MockClient((_) async => http.Response('{"results": []}', 200)));
  });
}
