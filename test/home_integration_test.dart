// HOME-01, HOME-03, D-07 : recherche, scan et notifications depuis l'accueil.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/providers/navigation_provider.dart';
import 'package:vigiconso/screens/barcode_scanner.dart';
import 'package:vigiconso/screens/search_screen.dart';

import 'helpers/fake_notifications.dart';
import 'helpers/main_screen_harness.dart';

const _field = Key('home-search-field');
const _cardTitle = 'Alertes instantanées';

void main() {
  setUpMainScreenTests();

  Future<void> submitSearch(WidgetTester t, String text) async {
    await t.enterText(find.byKey(_field), text);
    await t.testTextInput.receiveAction(TextInputAction.search);
    await settle(t);
  }

  Future<void> popPage(WidgetTester t, Type page) async {
    Navigator.of(t.element(find.byType(page))).pop();
    await settle(t);
  }

  testWidgets('valider une recherche ouvre SearchScreen avec le texte',
      (t) async {
    await withMainScreen(t, () async {
      await submitSearch(t, '  ');
      expect(find.byType(SearchScreen), findsNothing);

      await submitSearch(t, 'nutella');
      expect(t.widget<SearchScreen>(find.byType(SearchScreen)).initialQuery,
          'nutella');
      expect(selectedTab(t), kHomeTabIndex);

      await popPage(t, SearchScreen);
      expect(
          t.widget<TextField>(find.byKey(_field)).controller!.text, isEmpty);
    });
  });

  testWidgets('l\'icône de scan ouvre BarcodeScannerPage sans changer d\'onglet',
      (t) async {
    await withMainScreen(t, () async {
      // L'onglet Scanner, hors scène, n'est pas compté.
      expect(find.byType(BarcodeScannerPage), findsNothing);

      await t.tap(find.byTooltip('Scanner un code-barres'));
      await settle(t);

      expect(find.byType(BarcodeScannerPage), findsOneWidget);
      expect(selectedTab(t), kHomeTabIndex);

      await popPage(t, BarcodeScannerPage);
      expect(find.byKey(_field), findsOneWidget);
    });
  });

  testWidgets('l\'interrupteur d\'Alertes pilote la carte de l\'accueil',
      (t) async {
    final fake = FakeNotificationGateway(subscribed: false);
    await withMainScreen(t, gateway: fake, () async {
      Future<void> toggleInAlertes() async {
        await tapDestination(t, 'Alertes');
        // Le sous-onglet reste celui de la visite précédente.
        await t.tap(find.text('Abonnements'));
        await settle(t);
        await t.tap(find.widgetWithText(
            SwitchListTile, 'Notifications des rappels'));
        await settle(t);
        await tapDestination(t, 'Accueil');
      }

      expect(find.text(_cardTitle), findsOneWidget);

      await toggleInAlertes();
      expect(fake.subscribeCalls, 1);
      expect(find.text(_cardTitle), findsNothing);

      await toggleInAlertes();
      expect(fake.unsubscribeCalls, 1);
      expect(find.text(_cardTitle), findsOneWidget);
    });
  });

  testWidgets('« Activer les notifications » : succès puis carte retirée',
      (t) async {
    final fake = FakeNotificationGateway(subscribeResult: true);
    await withMainScreen(t, gateway: fake, () async {
      await t.tap(find.text('Activer les notifications'));
      await settle(t);

      expect(
          find.widgetWithText(SnackBar,
              'Notifications activées. Réglage disponible dans l\'onglet Alertes.'),
          findsOneWidget);
      expect(find.text(_cardTitle), findsNothing);
    });
  });

  testWidgets('« Activer les notifications » : refus, la carte reste',
      (t) async {
    final fake = FakeNotificationGateway(subscribeResult: false);
    await withMainScreen(t, gateway: fake, () async {
      await t.tap(find.text('Activer les notifications'));
      await settle(t);

      expect(
          find.widgetWithText(SnackBar,
              'Notifications non activées. Vérifiez les réglages de votre appareil.'),
          findsOneWidget);
      expect(find.text(_cardTitle), findsOneWidget);
    });
  });
}
