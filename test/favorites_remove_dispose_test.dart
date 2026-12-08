// WR-08 : écran Favoris fermé pendant l'écriture d'une suppression.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:vigiconso/providers/favorites_provider.dart';
import 'package:vigiconso/screens/favorites_screen.dart';

import 'helpers/offline_overrides.dart';

/// Les écritures attendent [gate], créé dans la zone du test (FakeAsync).
class _SlowStore extends InMemorySharedPreferencesStore {
  _SlowStore(super.data) : super.withData();

  late final Completer<void> gate;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    await gate.future;
    return super.setValue(valueType, key, value);
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  late _SlowStore store;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = _SlowStore({
      'flutter.favorites': jsonEncode([
        {'id': 1, 'libelle': 'Yaourt'},
        {'id': 2, 'libelle': 'Fromage'},
      ]),
    });
    SharedPreferencesStorePlatform.instance = store;
  });

  Future<ProviderContainer> openFavorites(WidgetTester t) async {
    store.gate = Completer<void>();
    await t.pumpWidget(ProviderScope(
      overrides: offlineTestOverrides(),
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => const FavoritesScreen())),
            child: const Text('ouvrir'),
          ),
        ),
      ),
    ));
    await t.tap(find.text('ouvrir'));
    await t.pumpAndSettle();
    expect(find.text('Mes favoris (2)'), findsOneWidget);
    return ProviderScope.containerOf(t.element(find.byType(FavoritesScreen)));
  }

  Future<void> leaveThenFinishWrite(WidgetTester t) async {
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.byType(FavoritesScreen), findsNothing);
    store.gate.complete();
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  testWidgets('retrait d\'un favori : aucune exception, liste à jour',
      (t) async {
    final container = await openFavorites(t);
    await t.tap(find.byTooltip('Retirer des favoris').first);
    await t.pump();

    await leaveThenFinishWrite(t);
    final left = await container.read(favoritesProvider.future);
    expect(left, hasLength(1));
  });

  testWidgets('tout supprimer : les favoris ne restent pas en mémoire',
      (t) async {
    final container = await openFavorites(t);
    await t.tap(find.byTooltip('Tout supprimer'));
    await t.pumpAndSettle();
    await t.tap(find.text('Supprimer'));
    await t.pumpAndSettle();

    await leaveThenFinishWrite(t);
    final left = await container.read(favoritesProvider.future);
    expect(left, isEmpty);
  });
}
