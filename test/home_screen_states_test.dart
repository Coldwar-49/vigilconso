// HomeScreen : états loading (shimmers), error (message) et data (libellé).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/screens/home_screen.dart';
import 'package:vigiconso/services/alerts_notifier.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/test_database.dart';

const _errorText = 'Impossible de charger les alertes.';

Map<String, dynamic> _rec(int id, String libelle) => {
      'id': id,
      'date_publication': '2026-11-20',
      'marque_produit': 'Marque$id',
      'categorie_produit': 'alimentation',
      'libelle': libelle,
    };

Future<LocalRappelStore> _seeded(List<Map<String, dynamic>> r) async {
  final s = LocalRappelStore(newTestDatabase());
  await s.replaceSnapshot(
      records: r,
      gtinsByRecallId: const {},
      syncedAtUtc: DateTime.utc(2026, 12, 1));
  return s;
}

Future<void> _pumpHome(WidgetTester t, Size size,
    {LocalRappelStore? store}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: offlineTestOverrides(store: store),
    child: const MaterialApp(home: HomeScreen()),
  ));
  await t.pump(const Duration(milliseconds: 100));
}

/// Purge les Timers (carrousel d'alertes, shimmer).
Future<void> _drain(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 20));
}

bool _isAlertShimmer(Widget w) => w.runtimeType.toString() == '_AlertCardShimmer';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    newAlertsNotifier.value = 0;
  });

  for (final size in const [Size(800, 600), Size(1280, 720)]) {
    final w = size.width.toInt();

    testWidgets('loading : shimmers affichés en attendant la requête ($w px)',
        (t) async {
      final pending = Completer<http.Response>();
      await http.runWithClient(() async {
        await _pumpHome(t, size);
        expect(find.byWidgetPredicate(_isAlertShimmer), findsWidgets);
        expect(find.text(_errorText), findsNothing);
        expect(t.takeException(), isNull);
        pending.complete(http.Response('{"results": []}', 200));
        await t.pump(const Duration(milliseconds: 100));
        await _drain(t);
      }, () => MockClient((_) => pending.future));
    });

    testWidgets('error : message affiché quand le chargement lève ($w px)',
        (t) async {
      SharedPreferences.setMockInitialValues({'last_seen_alert_date': 12345});
      final store = await _seeded([_rec(1, 'Rappel de test')]);
      await http.runWithClient(() async {
        await _pumpHome(t, size, store: store);
        await t.pump(const Duration(milliseconds: 200));
        expect(find.text(_errorText), findsOneWidget);
        expect(t.takeException(), isNull);
        await _drain(t);
      }, () => MockClient((_) async => http.Response('{"results": []}', 200)));
    });

    testWidgets('data : le libellé du rappel est visible ($w px)', (t) async {
      final store = await _seeded([_rec(1, 'Rappel de test')]);
      await http.runWithClient(() async {
        await _pumpHome(t, size, store: store);
        await t.pump(const Duration(milliseconds: 200));
        expect(find.textContaining('Rappel de test'), findsWidgets);
        expect(find.text(_errorText), findsNothing);
        expect(t.takeException(), isNull);
        await _drain(t);
      }, () => MockClient((_) async => http.Response('{"results": []}', 200)));
    });
  }
}
