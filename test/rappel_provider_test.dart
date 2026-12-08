import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'helpers/offline_overrides.dart';

void main() {
  group('rappelServiceProvider', () {
    test('provider is defined with correct type', () {
      // Verify the provider declaration is correct type
      expect(rappelServiceProvider, isA<AsyncNotifierProvider<RappelNotifier, List<Rappel>>>());
    });

    test('RappelNotifier can be instantiated', () {
      final notifier = RappelNotifier();
      expect(notifier, isNotNull);
    });
  });

  group('BL-1 : statut de sync rapporté par la liste', () {
    late FakeSyncController fake;
    late ProviderContainer container;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      fake = FakeSyncController();
      container =
          ProviderContainer(overrides: offlineTestOverrides(controller: fake));
      addTearDown(container.dispose);
      container.listen(rappelServiceProvider, (_, __) {});
    });

    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

    test('résultat error : échec rapporté, liste marquée locale', () async {
      await http.runWithClient(() async {
        await container.read(rappelServiceProvider.notifier).refresh(
            categoryKey: 'alimentation', forceRefresh: true);
        await settle();
        expect(fake.requestFailures, greaterThanOrEqualTo(1));
        expect(fake.requestSuccesses, 0);
        expect(container.read(listFromLocalProvider), isTrue);
        expect(container.read(listFromDriftProvider), isFalse);
      }, () => MockClient((_) async => throw Exception('hors ligne')));
    });

    test('vrai 200 : succès rapporté, drapeaux remis à faux', () async {
      await http.runWithClient(() async {
        await container.read(rappelServiceProvider.notifier).refresh(
            categoryKey: 'alimentation', forceRefresh: true);
        await settle();
        expect(fake.requestSuccesses, greaterThanOrEqualTo(1));
        expect(fake.requestFailures, 0);
        expect(container.read(listFromLocalProvider), isFalse);
      }, () => MockClient((_) async =>
          http.Response('{"results": [{"id": 1, "libelle": "x"}]}', 200)));
    });

    test('cache frais de 5 min : statut inchangé', () async {
      // 1) un vrai 200 remplit le cache
      await http.runWithClient(() async {
        await container.read(rappelServiceProvider.notifier).refresh(
            categoryKey: 'alimentation', forceRefresh: true);
      }, () => MockClient((_) async =>
          http.Response('{"results": [{"id": 1, "libelle": "x"}]}', 200)));
      await settle();
      final before = fake.requestSuccesses;
      const offline = SyncStatus(offline: true, phase: SyncPhase.failed);
      fake.setStatus(offline);
      // 2) sans forceRefresh : le cache répond, aucune requête
      await http.runWithClient(() async {
        await container
            .read(rappelServiceProvider.notifier)
            .refresh(categoryKey: 'alimentation');
        await settle();
        expect(fake.requestSuccesses, before);
        expect(fake.requestFailures, 0);
        expect(container.read(syncControllerProvider).offline, isTrue);
        expect(container.read(syncControllerProvider).phase, SyncPhase.failed);
        expect(container.read(listFromLocalProvider), isFalse);
      }, () => MockClient((_) async => fail('aucune requête attendue')));
    });
  });

  test('WR-03 : les deux requêtes échouent puis le réseau revient, '
      'la catégorie demandée reste en erreur', () async {
    SharedPreferences.setMockInitialValues({});
    var online = false;
    var requests = 0;
    await http.runWithClient(() async {
      final container = ProviderContainer(overrides: offlineTestOverrides());
      addTearDown(container.dispose);
      // Comme à l'ouverture de l'écran : build() charge « all » et refresh()
      // demande la catégorie pendant ce chargement.
      container.listen(rappelServiceProvider, (_, __) {});
      await container
          .read(rappelServiceProvider.notifier)
          .refresh(categoryKey: 'alimentation');
      final failedRequests = requests;
      online = true;
      // Les premiers réessais automatiques tomberaient à 200 et 600 ms.
      await Future<void>.delayed(const Duration(milliseconds: 900));
      final state = container.read(rappelServiceProvider);
      expect(requests, failedRequests);
      expect(state.isLoading, isFalse);
      expect(state.hasError, isTrue);
    },
        () => MockClient((_) async {
              requests++;
              if (!online) throw http.ClientException('offline');
              return http.Response(
                  '{"results": [{"id": 1, "libelle": "autre catégorie"}]}', 200);
            }));
  });
}
