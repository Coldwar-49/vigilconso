// HOME-04 : de l'accueil vers Alertes, dans MainScreen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/providers/navigation_provider.dart';
import 'package:vigiconso/services/alerts_notifier.dart';

import 'helpers/main_screen_harness.dart';
import 'helpers/subscription_seed.dart';

void main() {
  setUpMainScreenTests();

  int subTab(WidgetTester t) =>
      t.widget<TabBar>(find.byType(TabBar)).controller!.index;

  testWidgets('« Choisir mes marques » ouvre Alertes > Abonnements',
      (t) async {
    await withMainScreen(t, () async {
      await t.tap(find.text('Choisir mes marques'));
      await settle(t);

      expect(selectedTab(t), kAlertesTabIndex);
      expect(subTab(t), AlertesSubTab.abonnements.index);
      expect(find.text('Marques suivies'), findsOneWidget);
    });
  });

  testWidgets('« Voir tout » ouvre Alertes > Fil', (t) async {
    SharedPreferences.setMockInitialValues(
        subscriptionPrefs(brands: ['Danone']));
    await withMainScreen(t, () async {
      // Part du sous-onglet Abonnements : Fil n'est pas acquis par défaut.
      await tapDestination(t, 'Alertes');
      await t.tap(find.text('Abonnements'));
      await settle(t);
      expect(subTab(t), AlertesSubTab.abonnements.index);
      await tapDestination(t, 'Accueil');

      await t.tap(find.text('Voir tout'));
      await settle(t);

      expect(selectedTab(t), kAlertesTabIndex);
      expect(subTab(t), AlertesSubTab.fil.index);
    });
  });

  testWidgets('revenir sur Accueil après « Voir tout » vide le badge',
      (t) async {
    SharedPreferences.setMockInitialValues(
        subscriptionPrefs(brands: ['Danone']));
    await withMainScreen(t, () async {
      await t.tap(find.text('Voir tout'));
      await settle(t);
      expect(selectedTab(t), kAlertesTabIndex);
      newAlertsNotifier.value = 3;
      await t.pump();

      await tapDestination(t, 'Accueil');

      expect(selectedTab(t), kHomeTabIndex);
      expect(newAlertsNotifier.value, 0);
    });
  });
}
