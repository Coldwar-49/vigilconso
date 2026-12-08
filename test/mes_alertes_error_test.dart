// Fil en erreur : pas de réessai automatique (WR-01) et tirer-pour-actualiser
// sans exception non interceptée (WR-02).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vigiconso/models/subscriptions.dart';
import 'package:vigiconso/providers/mes_alertes_provider.dart';
import 'package:vigiconso/providers/subscription_provider.dart';

import 'helpers/offline_overrides.dart';

class _BrandSubsNotifier extends SubscriptionNotifier {
  @override
  Future<Subscriptions> build() async =>
      const Subscriptions(brands: ['nestlé'], categories: []);
}

void main() {
  test('WR-01 : échec sans base locale, erreur immédiate et sans relance',
      () async {
    var requests = 0;
    await http.runWithClient(() async {
      final container = ProviderContainer(overrides: [
        ...offlineTestOverrides(),
        subscriptionProvider.overrideWith(_BrandSubsNotifier.new),
      ]);
      addTearDown(container.dispose);
      container.listen(mesAlertesProvider, (_, __) {});
      // Les deux premiers réessais automatiques tomberaient à 200 et 600 ms.
      await Future<void>.delayed(const Duration(milliseconds: 900));
      final value = container.read(mesAlertesProvider);
      expect(value.isLoading, isFalse);
      expect(value.hasError, isTrue);
      expect(requests, 1);
    },
        () => MockClient((_) async {
              requests++;
              throw http.ClientException('offline');
            }));
  });
}
