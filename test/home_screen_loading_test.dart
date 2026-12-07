// L'accueil ne doit pas lever d'erreur de mise en page : chargement, 320 px,
// texte à 200 %, thème sombre.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/screens/home_screen.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/subscription_seed.dart';
import 'helpers/test_database.dart';

Future<void> _pumpExtreme(WidgetTester t, Size size, ThemeMode mode,
    {LocalRappelStore? store}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = 2.0;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(ProviderScope(
    overrides: offlineTestOverrides(store: store),
    child: MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      home: const HomeScreen(),
    ),
  ));
  await t.pump(const Duration(milliseconds: 100));
}

Future<LocalRappelStore> _longRecords() async {
  final store = LocalRappelStore(newTestDatabase());
  await store.replaceSnapshot(
      records: [
        for (var i = 1; i <= 5; i++)
          {
            'id': i,
            'date_publication': DateTime.now().toIso8601String(),
            'marque_produit': 'Une marque au nom particulièrement long $i',
            'categorie_produit': 'alimentation',
            'libelle': 'Un libellé de produit particulièrement long numéro $i',
          }
      ],
      gtinsByRecallId: const {},
      syncedAtUtc: DateTime.utc(2026, 12, 1));
  return store;
}

http.Client _emptyApi() =>
    MockClient((_) async => http.Response('{"results": []}', 200));

void main() {
  for (final size in const [Size(800, 600), Size(1280, 720)]) {
    testWidgets('chargement sans erreur en ${size.width.toInt()} px',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final pending = Completer<http.Response>();

      await http.runWithClient(() async {
        await tester.pumpWidget(
            ProviderScope(
            overrides: offlineTestOverrides(),
            child: const MaterialApp(home: HomeScreen())));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);

        pending.complete(http.Response('{"results": []}', 200));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 20));
      }, () => MockClient((_) => pending.future));
    });
  }

  for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('320 px, 200 %, ${mode.name} : chargement puis toute la page',
        (t) async {
      SharedPreferences.setMockInitialValues(
          subscriptionPrefs(brands: ['Une marque au nom particulièrement long']));
      final store = await _longRecords();
      await http.runWithClient(() async {
        await _pumpExtreme(t, const Size(320, 640), mode, store: store);
        expect(t.takeException(), isNull);
        await t.pump(const Duration(milliseconds: 300));
        final position =
            t.state<ScrollableState>(find.byType(Scrollable).first).position;
        for (var y = 0.0; y < position.maxScrollExtent; y += 300) {
          position.jumpTo(y);
          await t.pump(const Duration(milliseconds: 50));
          expect(t.takeException(), isNull);
        }
        position.jumpTo(position.maxScrollExtent);
        await t.pump(const Duration(milliseconds: 50));
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 20));
      }, _emptyApi);
    });

    testWidgets('320 px, 200 %, ${mode.name} : rangée des catégories',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      final store = await _longRecords();
      await http.runWithClient(() async {
        await _pumpExtreme(t, const Size(320, 2400), mode, store: store);
        await t.pump(const Duration(milliseconds: 300));
        // La rangée est sous les 5 cartes : on l'amène dans la vue.
        await t.scrollUntilVisible(find.text('Toutes les catégories'), 200,
            scrollable: find.byType(Scrollable).first);
        await t.pump(const Duration(milliseconds: 100));
        expect(t.takeException(), isNull);
        final link = find.text('Toutes les catégories').hitTestable();
        expect(link, findsOneWidget);
        expect(t.getTopLeft(link).dy,
            greaterThanOrEqualTo(t.getBottomLeft(find.text('Catégories')).dy));
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 20));
      }, _emptyApi);
    });
  }
}
