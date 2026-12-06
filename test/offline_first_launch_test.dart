import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/screens/alertes_screen.dart';
import 'package:vigiconso/screens/favorites_screen.dart';
import 'package:vigiconso/screens/home_screen.dart';
import 'package:vigiconso/screens/main_screen.dart';
import 'helpers/offline_overrides.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/widgets/first_launch_offline_view.dart';

void main() {
  Widget wrap(Widget w) => MaterialApp(home: Scaffold(body: w));

  testWidgets('affiche le message D-08 et appelle onRetry', (t) async {
    var n = 0;
    await t.pumpWidget(wrap(FirstLaunchOfflineView(onRetry: () => n++)));
    expect(find.text('Connectez-vous une première fois pour télécharger les rappels'), findsOneWidget);
    expect(find.textContaining('reprendra automatiquement'), findsOneWidget);
    await t.tap(find.text('Réessayer'));
    expect(n, 1);
  });

  testWidgets('retrying désactive le bouton et montre un indicateur', (t) async {
    var n = 0;
    await t.pumpWidget(wrap(FirstLaunchOfflineView(onRetry: () => n++, retrying: true)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await t.tap(find.text('Réessayer'), warnIfMissed: false);
    expect(n, 0);
  });

  group('MainScreen D-08', () {
    const gateText =
        'Connectez-vous une première fois pour télécharger les rappels';
    setUpAll(() => initializeDateFormatting('fr_FR'));
    const gatedStatus = SyncStatus(
        localEmpty: true, offline: true, noConnectivity: true);

    setUp(() {
      SharedPreferences.setMockInitialValues({});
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

    Future<void> pumpMain(WidgetTester t, FakeSyncController c) async {
      await t.pumpWidget(ProviderScope(
        overrides: offlineTestOverrides(controller: c),
        child: const MaterialApp(home: MainScreen()),
      ));
      await t.pump(const Duration(milliseconds: 100));
    }

    Future<void> teardownTree(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 20));
    }

    testWidgets('gate sur Accueil, Rappels, Scanner ; Favoris et Alertes accessibles',
        (t) async {
      final c = FakeSyncController(gatedStatus);
      await pumpMain(t, c);
      expect(find.text(gateText), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      await t.tap(find.text('Rappels'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text(gateText), findsOneWidget);

      await t.tap(find.text('Scanner'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text(gateText), findsOneWidget);

      await t.tap(find.text('Favoris'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text(gateText), findsNothing);
      expect(find.byType(FavoritesScreen), findsOneWidget);

      await t.tap(find.text('Alertes'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byType(AlertesScreen), findsOneWidget);
      // Plan 04-12 : seul le sous-onglet Fil affiche la vue D-08.
      expect(find.text(gateText), findsOneWidget);
      await t.tap(find.widgetWithText(Tab, 'Abonnements'));
      await t.pump(const Duration(milliseconds: 600));
      // Le sous-onglet Abonnements reste sélectionnable (non bloqué).
      expect(find.widgetWithText(Tab, 'Abonnements'), findsOneWidget);
      await teardownTree(t);
    });

    testWidgets('Réessayer appelle sync(force: true)', (t) async {
      final c = FakeSyncController(gatedStatus);
      await pumpMain(t, c);
      await t.tap(find.text('Réessayer'));
      await t.pump();
      expect(c.syncCalls, [true]);
      await teardownTree(t);
    });

    testWidgets('le gate disparaît après une sync réussie', (t) async {
      final c = FakeSyncController(gatedStatus);
      await pumpMain(t, c);
      expect(find.text(gateText), findsOneWidget);
      c.setStatus(SyncStatus(lastSuccessAt: DateTime.utc(2026, 12, 1)));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text(gateText), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      await teardownTree(t);
    });

    testWidgets('B5 : connecté mais 1re sync échouée -> pas de gate', (t) async {
      final c = FakeSyncController(const SyncStatus(
          localEmpty: true, offline: true, phase: SyncPhase.failed));
      await pumpMain(t, c);
      expect(find.text(gateText), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      await teardownTree(t);
    });

    testWidgets('B5 : cache hérité ne contourne pas le gate', (t) async {
      SharedPreferences.setMockInitialValues(
          {'cached_rappels_v4_all': '[{"id":1}]'});
      final c = FakeSyncController(gatedStatus);
      await pumpMain(t, c);
      expect(find.text(gateText), findsOneWidget);
      await t.tap(find.text('Rappels'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text(gateText), findsOneWidget);
      await teardownTree(t);
    });
  });
}
