// HOME-04 : navigation partagée entre onglets et sous-onglets d'Alertes.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/navigation_provider.dart';
import 'package:vigiconso/screens/main_screen.dart';
import 'package:vigiconso/services/alerts_notifier.dart';

import 'helpers/offline_overrides.dart';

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

  group('MainScreen', () {
    setUpAll(() => initializeDateFormatting('fr_FR'));

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      newAlertsNotifier.value = 0;
      final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      m.setMockMethodCallHandler(
          const MethodChannel('flutter.baseflow.com/permissions/methods'),
          (call) async {
        if (call.method == 'checkPermissionStatus') return 1;
        if (call.method == 'requestPermissions') {
          return <int, int>{for (final p in (call.arguments as List)) p as int: 1};
        }
        return null;
      });
      m.setMockMethodCallHandler(
          const MethodChannel('dev.steenbakker.mobile_scanner/scanner/method'),
          (call) async => null);
      m.setMockStreamHandler(
          const EventChannel('dev.steenbakker.mobile_scanner/scanner/event'),
          MockStreamHandler.inline(onListen: (_, __) {}));
    });

    tearDown(() {
      newAlertsNotifier.value = 0;
      final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      m.setMockMethodCallHandler(
          const MethodChannel('flutter.baseflow.com/permissions/methods'), null);
      m.setMockMethodCallHandler(
          const MethodChannel('dev.steenbakker.mobile_scanner/scanner/method'),
          null);
      m.setMockStreamHandler(
          const EventChannel('dev.steenbakker.mobile_scanner/scanner/event'),
          null);
    });

    // Pas de pumpAndSettle : les squelettes de chargement s'animent en boucle.
    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 3; i++) {
        await t.pump(const Duration(milliseconds: 500));
      }
    }

    Future<void> teardownTree(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 20));
    }

    /// Monte MainScreen (sync déjà faite, réseau factice) puis joue [body].
    Future<void> withMain(
      WidgetTester t,
      Future<void> Function(ProviderContainer container) body,
    ) async {
      final container = ProviderContainer(
        overrides: offlineTestOverrides(
          controller: FakeSyncController(
              SyncStatus(lastSuccessAt: DateTime.utc(2026, 12, 1))),
        ),
      );
      addTearDown(container.dispose);
      await http.runWithClient(() async {
        await t.pumpWidget(UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: MainScreen()),
        ));
        await settle(t);
        await body(container);
        await teardownTree(t);
      }, () => MockClient((_) async => http.Response('{"results":[]}', 200)));
    }

    int selectedTab(WidgetTester t) =>
        t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

    int subTab(WidgetTester t) =>
        t.widget<TabBar>(find.byType(TabBar)).controller!.index;

    testWidgets('openAlertes(abonnements) ouvre Alertes > Abonnements',
        (t) async {
      await withMain(t, (container) async {
        container
            .read(navigationProvider.notifier)
            .openAlertes(AlertesSubTab.abonnements);
        await settle(t);

        expect(selectedTab(t), kAlertesTabIndex);
        expect(subTab(t), AlertesSubTab.abonnements.index);
        expect(find.text('Marques suivies'), findsOneWidget);
      });
    });

    testWidgets('openAlertes(fil) revient sur le sous-onglet Fil', (t) async {
      await withMain(t, (container) async {
        final nav = container.read(navigationProvider.notifier);
        nav.openAlertes(AlertesSubTab.abonnements);
        await settle(t);
        expect(subTab(t), AlertesSubTab.abonnements.index);

        nav.openAlertes(AlertesSubTab.fil);
        await settle(t);

        expect(selectedTab(t), kAlertesTabIndex);
        expect(subTab(t), AlertesSubTab.fil.index);
        expect(find.text('Marques suivies'), findsNothing);
      });
    });

    testWidgets('revenir sur Accueil remet le badge à zéro', (t) async {
      await withMain(t, (container) async {
        newAlertsNotifier.value = 3;
        await t.pump();

        await t.tap(find.widgetWithText(NavigationDestination, 'Alertes'));
        await settle(t);
        expect(selectedTab(t), kAlertesTabIndex);
        expect(newAlertsNotifier.value, 3);

        await t.tap(find.widgetWithText(NavigationDestination, 'Accueil'));
        await settle(t);
        expect(selectedTab(t), kHomeTabIndex);
        expect(newAlertsNotifier.value, 0);
      });
    });
  });
}
