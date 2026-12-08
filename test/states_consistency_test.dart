// POLISH-01 : états de chargement, vide et erreur homogènes.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/screens/home_screen.dart';
import 'package:vigiconso/widgets/first_launch_offline_view.dart';
import 'package:vigiconso/widgets/home/latest_alert_card.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
import 'package:vigiconso/widgets/state_message.dart';

import 'helpers/fake_notifications.dart';
import 'helpers/offline_overrides.dart';
import 'helpers/pump_themed.dart';

const _networkText = 'Vérifiez votre connexion, puis réessayez.';

Future<void> _pump(WidgetTester t, Widget screen,
    {SyncStatus status = const SyncStatus()}) async {
  t.view.physicalSize = const Size(800, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [
      ...offlineTestOverrides(initial: status),
      fakeNotificationsOverride(FakeNotificationGateway(subscribed: true)),
    ],
    child: MaterialApp(theme: AppTheme.light, home: screen),
  ));
  // Les squelettes tournent en boucle : pas de pumpAndSettle.
  await t.pump(const Duration(milliseconds: 100));
  await t.pump(const Duration(milliseconds: 200));
}

/// Démonte l'écran et purge les Timers restants.
Future<void> _drain(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 20));
}

http.Client _emptyApi() =>
    MockClient((_) async => http.Response('{"results": []}', 200));

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Accueil', () {
    testWidgets('erreur : StateMessage et « Réessayer » relance', (t) async {
      var down = true;
      await http.runWithClient(() async {
        await _pump(t, const HomeScreen());
        final state = find.widgetWithText(
            StateMessage, 'Impossible de charger les alertes');
        expect(state, findsOneWidget);
        expect(t.widget<StateMessage>(state).isError, isTrue);
        expect(t.widget<StateMessage>(state).icon, Icons.wifi_off_rounded);
        expect(find.text(_networkText), findsOneWidget);

        down = false;
        await t.tap(find.text('Réessayer'));
        await t.pump(const Duration(milliseconds: 300));
        await t.pump(const Duration(milliseconds: 300));
        expect(state, findsNothing);
        expect(find.byType(LatestAlertCard), findsOneWidget);
        await _drain(t);
      },
          () => MockClient((_) async => down
              ? http.Response('panne', 500)
              : http.Response(
                  '{"results": [{"id": 1, "libelle": "Rappel reseau"}]}',
                  200)));
    });

    testWidgets('vide en ligne', (t) async {
      await http.runWithClient(() async {
        await _pump(t, const HomeScreen());
        expect(
            find.widgetWithText(StateMessage, 'Aucune alerte disponible'),
            findsOneWidget);
        expect(
            find.text('Tirez vers le bas pour actualiser.'), findsOneWidget);
        expect(find.byType(OfflineEmptyState), findsNothing);
        await _drain(t);
      }, _emptyApi);
    });

    testWidgets('vide hors ligne : jamais « aucune alerte »', (t) async {
      await http.runWithClient(() async {
        await _pump(t, const HomeScreen(),
            status: const SyncStatus(offline: true));
        expect(find.byType(OfflineEmptyState), findsOneWidget);
        expect(find.textContaining('Aucune alerte disponible'), findsNothing);
        expect(t.takeException(), isNull);
        await _drain(t);
      }, _emptyApi);
    });

    testWidgets('chargement : squelettes communs', (t) async {
      final pending = Completer<http.Response>();
      await http.runWithClient(() async {
        await _pump(t, const HomeScreen());
        expect(find.byType(RappelCardShimmer), findsWidgets);
        pending.complete(http.Response('{"results": []}', 200));
        await t.pump(const Duration(milliseconds: 100));
        await _drain(t);
      }, () => MockClient((_) => pending.future));
    });
  });

  testWidgets('premier lancement hors ligne : 360x640 à 200 %', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await pumpThemed(
        t, FirstLaunchOfflineView(onRetry: () {}, retrying: true),
        textScale: 2);
    expect(t.takeException(), isNull);
    expect(find.byType(StateMessage), findsOneWidget);
    expect(t.widget<StateMessage>(find.byType(StateMessage)).isError, isTrue);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
