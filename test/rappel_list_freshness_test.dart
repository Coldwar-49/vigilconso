// Régression UAT phase 3 : la liste des rappels ne se mettait pas à jour.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/rappel.dart';
import 'helpers/test_database.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/screens/rappel_screen.dart';
import 'package:vigiconso/services/rappel_service.dart';

/// Modifie l'état comme le vrai refresh(), sans réseau.
class _SpyNotifier extends RappelNotifier {
  _SpyNotifier([this.rappels = const []]);

  final List<Rappel> rappels;
  final List<bool> forced = [];

  @override
  Future<List<Rappel>> build() async => rappels;

  @override
  Future<void> refresh(
      {String categoryKey = 'all', bool forceRefresh = false}) async {
    state = const AsyncValue.loading();
    forced.add(forceRefresh);
    state = AsyncValue.data(rappels);
  }
}

Future<_SpyNotifier> _openList(WidgetTester tester,
    [List<Rappel> rappels = const []]) async {
  SharedPreferences.setMockInitialValues({});
  final spy = _SpyNotifier(rappels);
  await tester.pumpWidget(ProviderScope(
    overrides: [rappelServiceProvider.overrideWith(() => spy)],
    child: const MaterialApp(
      home: RappelListScreen(
          categoryKey: 'all', categoryTitle: 'Tous les rappels'),
    ),
  ));
  await tester.pumpAndSettle();
  return spy;
}

Future<Uri> _requestedUri({required bool newestFirst}) async {
  SharedPreferences.setMockInitialValues({});
  late Uri uri;
  await http.runWithClient(
    () => RappelService.fetchRappels(
        categoryKey: 'all', newestFirst: newestFirst),
    () => MockClient((request) async {
      uri = request.url;
      return http.Response('{"results": []}', 200);
    }),
  );
  return uri;
}

void main() {
  testWidgets('ouvrir la liste charge les rappels sans erreur', (tester) async {
    final spy = await _openList(tester);
    expect(tester.takeException(), isNull);
    expect(spy.forced, [false]);
  });

  testWidgets('les cartes sont visibles dès la première ouverture',
      (tester) async {
    await _openList(tester,
        const [Rappel(id: 1, libelle: 'Yaourt', marqueProduit: 'Marque')]);
    final fade = tester.widget<FadeTransition>(find
        .ancestor(
            of: find.text('Yaourt'), matching: find.byType(FadeTransition))
        .first);
    expect(fade.opacity.value, 1.0);
  });

  testWidgets('"Actualiser" ignore le cache', (tester) async {
    final spy = await _openList(tester);
    tester.takeException();
    spy.forced.clear();
    await tester.tap(find.text('Actualiser'));
    await tester.pumpAndSettle();
    expect(spy.forced, [true]);
  });

  test('la requête demande les rappels les plus récents', () async {
    final uri = await _requestedUri(newestFirst: true);
    expect(uri.queryParameters['order_by'], 'date_publication desc');
  });

  test('le tri "ancien" demande les plus anciens', () async {
    final uri = await _requestedUri(newestFirst: false);
    expect(uri.queryParameters['order_by'], 'date_publication asc');
  });

  test("le chargement initial n'écrase pas la catégorie demandée", () async {
    SharedPreferences.setMockInitialValues({});
    await http.runWithClient(() async {
      final container = ProviderContainer(
          overrides: [
            localRappelStoreProvider.overrideWithValue(LocalRappelStore(newTestDatabase())),
          ]);
      addTearDown(container.dispose);
      container.listen(rappelServiceProvider, (_, __) {});
      await container
          .read(rappelServiceProvider.notifier)
          .refresh(categoryKey: 'alimentation');
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final libelles = container
          .read(rappelServiceProvider)
          .value
          ?.map((r) => r.libelle)
          .toList();
      expect(libelles, ['categorie']);
    }, () => MockClient((request) async {
          final isCategory =
              request.url.queryParameters['where']!.contains('categorie_produit');
          // La requête initiale ("toutes") répond en dernier.
          if (!isCategory) {
            await Future<void>.delayed(const Duration(milliseconds: 100));
          }
          final libelle = isCategory ? 'categorie' : 'toutes';
          return http.Response(
              '{"results": [{"id": 1, "libelle": "$libelle"}]}', 200);
        }));
  });
}
