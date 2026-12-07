// HOME-04 : navigation partagée entre onglets et sous-onglets d'Alertes.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/providers/navigation_provider.dart';

void main() {
  test('NavigationController : transitions et séquence', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    NavigationRequest read() => container.read(navigationProvider);
    final nav = container.read(navigationProvider.notifier);

    expect(read().tab, kHomeTabIndex);
    expect(read().alertesSubTab, isNull);
    expect(read().sequence, 0);

    nav.openAlertes(AlertesSubTab.abonnements);
    expect(read().tab, kAlertesTabIndex);
    expect(read().alertesSubTab, AlertesSubTab.abonnements);
    expect(read().sequence, 1);

    nav.openAlertes(AlertesSubTab.abonnements);
    expect(read().sequence, 2);

    nav.selectTab(1);
    expect(read().tab, 1);
    expect(read().alertesSubTab, isNull);
  });
}
