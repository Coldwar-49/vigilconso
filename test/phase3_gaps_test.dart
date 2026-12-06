// Regression tests for the gaps listed in 03-VERIFICATION.md.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/providers/mes_alertes_provider.dart';
import 'package:vigiconso/providers/subscription_provider.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/subscription_service.dart';
import 'helpers/test_database.dart';

/// Category key -> real `categorie_produit` value (API group_by, 2026-12-04).
const _apiValues = {
  'alimentation': 'alimentation',
  'automobile': 'automobiles et moyens de déplacement',
  'bebe_enfant': 'bébés-enfants (hors alimentaire)',
  'hygiene_beaute': 'hygiène-beauté',
  'vetement_mode': 'vêtements, mode, epi',
  'sport_loisirs': 'sports-loisirs',
  'maison_habitat': 'maison-habitat',
  'appareils_outils': 'appareils électriques, outils',
  'equipements_communication': 'equipements de communication',
  'autres': 'autres',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('category keys match real API values', () {
    for (final e in _apiValues.entries) {
      test(e.key, () {
        expect(
          SubscriptionService.matchesSubscriptions('', e.value, [], [e.key]),
          isTrue,
        );
      });
    }
  });

  group('foreground notification filter', () {
    late List<String> calls;
    Future<void> run(Map<String, dynamic>? data) =>
        SubscriptionService.filterForegroundNotification(
          data,
          preventDefault: () => calls.add('prevent'),
          display: () => calls.add('display'),
        );
    setUp(() => calls = []);

    test('prevents default before any async gap', () async {
      final pending = run({'marque': 'Other'});
      expect(calls, ['prevent']);
      await pending;
      expect(calls, ['prevent']);
    });

    test('displays a category-only match', () async {
      SharedPreferences.setMockInitialValues(
          {'subscription_categories': '["bebe_enfant"]'});
      await run({'categorie': 'bébés-enfants (hors alimentaire)'});
      expect(calls, ['prevent', 'display']);
    });

    test('displays when subscriptions cannot be read', () async {
      SharedPreferences.setMockInitialValues(
          {'subscription_brands': 'not json'});
      await run({'marque': 'Nestlé'});
      expect(calls, ['prevent', 'display']);
    });

    test('leaves a notification without data untouched', () async {
      await run(null);
      expect(calls, ['display']);
    });
  });

  group('Mes alertes feed', () {
    late List<Uri> requests;
    http.Client client() => MockClient((request) async {
          requests.add(request.url);
          return http.Response.bytes(
            utf8.encode(jsonEncode({
              'results': [
                {'id': 1, 'libelle': 'Yaourt', 'marque_produit': 'Nestlé'},
              ],
            })),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });
    setUp(() => requests = []);

    test('queries the API for followed brands and categories', () async {
      SharedPreferences.setMockInitialValues({
        'subscription_brands': '["Nestlé"]',
        'subscription_categories': '["sport_loisirs"]',
      });
      await http.runWithClient(() async {
        final container = ProviderContainer(
          overrides: [
            localRappelStoreProvider.overrideWithValue(LocalRappelStore(newTestDatabase())),
          ]);
        addTearDown(container.dispose);
        container.listen(mesAlertesProvider, (_, __) {});
        await container.read(alertesRappelsProvider.future);

        expect(container.read(mesAlertesProvider).value, hasLength(1));
        final where = requests.single.queryParameters['where'];
        expect(where, contains('search(marque_produit,"Nestlé")'));
        expect(where, contains('categorie_produit="sports-loisirs"'));
        expect(requests.single.queryParameters['order_by'],
            'date_publication desc');
      }, client);
    });

    test('makes no request without subscriptions', () async {
      await http.runWithClient(() async {
        final container = ProviderContainer(
          overrides: [
            localRappelStoreProvider.overrideWithValue(LocalRappelStore(newTestDatabase())),
          ]);
        addTearDown(container.dispose);
        container.listen(mesAlertesProvider, (_, __) {});
        expect(await container.read(alertesRappelsProvider.future), isEmpty);
        expect(requests, isEmpty);
      }, client);
    });
  });

  testWidgets('following from the details page updates subscriptionProvider',
      (tester) async {
    // OneSignal tag sync never completes on an unmocked channel here.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('OneSignal#user'), (_) async => null);
    final container = ProviderContainer(
          overrides: [
            localRappelStoreProvider.overrideWithValue(LocalRappelStore(newTestDatabase())),
          ]);
    addTearDown(container.dispose);
    container.listen(subscriptionProvider, (_, __) {});
    await container.read(subscriptionProvider.future);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        home: RappelDetailsPage(
            rappel: {'libelle': 'Yaourt', 'marque_produit': 'Nestlé'}),
      ),
    ));
    await tester.tap(find.byTooltip('Suivre cette marque'));
    await tester.pumpAndSettle();

    final subs = await container.read(subscriptionProvider.future);
    expect(subs.brands, ['Nestlé']);
  });
}
