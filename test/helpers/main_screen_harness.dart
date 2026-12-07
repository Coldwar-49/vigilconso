// Mise en place commune des tests d'intégration de l'accueil dans MainScreen.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/screens/main_screen.dart';
import 'package:vigiconso/services/alerts_notifier.dart';

import 'fake_notifications.dart';
import 'offline_overrides.dart';

const _permissions =
    MethodChannel('flutter.baseflow.com/permissions/methods');
const _scannerMethod =
    MethodChannel('dev.steenbakker.mobile_scanner/scanner/method');
const _scannerEvent =
    EventChannel('dev.steenbakker.mobile_scanner/scanner/event');

/// À appeler en tête de `main` : canaux natifs simulés, préférences vides.
void setUpMainScreenTests() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    newAlertsNotifier.value = 0;
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(_permissions, (call) async {
      if (call.method == 'checkPermissionStatus') return 1;
      if (call.method == 'requestPermissions') {
        return <int, int>{for (final p in (call.arguments as List)) p as int: 1};
      }
      return null;
    });
    m.setMockMethodCallHandler(_scannerMethod, (call) async => null);
    m.setMockStreamHandler(
        _scannerEvent, MockStreamHandler.inline(onListen: (_, __) {}));
  });

  tearDown(() {
    newAlertsNotifier.value = 0;
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(_permissions, null);
    m.setMockMethodCallHandler(_scannerMethod, null);
    m.setMockStreamHandler(_scannerEvent, null);
  });
}

// Pas d'attente de stabilisation : les squelettes s'animent en boucle.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.pump(const Duration(milliseconds: 500));
  }
}

/// Monte MainScreen (sync déjà faite, réseau factice) puis joue [body].
/// La vue est assez haute pour que tout l'accueil soit construit : l'absence
/// d'un bloc est alors significative.
Future<void> withMainScreen(
  WidgetTester t,
  Future<void> Function() body, {
  FakeNotificationGateway? gateway,
}) async {
  t.view.physicalSize = const Size(800, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final container = ProviderContainer(
    overrides: [
      ...offlineTestOverrides(
        controller: FakeSyncController(
            SyncStatus(lastSuccessAt: DateTime.utc(2026, 12, 1))),
      ),
      fakeNotificationsOverride(gateway ?? FakeNotificationGateway()),
    ],
  );
  addTearDown(container.dispose);
  await http.runWithClient(() async {
    await t.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: MainScreen()),
    ));
    await settle(t);
    await body();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  }, () => MockClient((_) async => http.Response('{"results":[]}', 200)));
}

int selectedTab(WidgetTester t) => t
    .widget<NavigationBar>(find.byType(NavigationBar, skipOffstage: false))
    .selectedIndex;

Future<void> tapDestination(WidgetTester t, String label) async {
  await t.tap(find.widgetWithText(NavigationDestination, label));
  await settle(t);
}
