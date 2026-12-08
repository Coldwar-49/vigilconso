// POLISH-01 : états de chargement, vide et erreur homogènes.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:mobile_scanner/src/mobile_scanner_view_attributes.dart';
import 'package:mobile_scanner/src/objects/start_options.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/follow_summary_provider.dart';
import 'package:vigiconso/screens/alertes_screen.dart';
import 'package:vigiconso/screens/barcode_scanner.dart';
import 'package:vigiconso/screens/follow_rappels_screen.dart';
import 'package:vigiconso/screens/home_screen.dart';
import 'package:vigiconso/screens/search_screen.dart';
import 'package:vigiconso/widgets/first_launch_offline_view.dart';
import 'package:vigiconso/widgets/home/latest_alert_card.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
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

/// Caméra factice : [failure] est levée au démarrage.
class _FakeCamera extends MobileScannerPlatform {
  Object? failure;

  @override
  Stream<BarcodeCapture?> get barcodesStream => const Stream.empty();

  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();

  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();

  @override
  Future<MobileScannerViewAttributes> start(StartOptions startOptions) async {
    final error = failure;
    if (error != null) throw error;
    return const MobileScannerViewAttributes(
        currentTorchMode: TorchState.unavailable, size: Size(640, 480));
  }

  @override
  Widget buildCameraView() => const SizedBox.expand();

  @override
  Future<void> stop() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<void> updateScanWindow(Rect? window) async {}
}

const _permissions = MethodChannel('flutter.baseflow.com/permissions/methods');

/// Statut de permission_handler : 0 = refusée, 1 = accordée.
void _mockPermission(WidgetTester t, int Function() status) {
  final messenger = t.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_permissions, (call) async {
    if (call.method == 'requestPermissions') {
      return <int, int>{
        for (final p in call.arguments as List) p as int: status()
      };
    }
    return status();
  });
  addTearDown(() => messenger.setMockMethodCallHandler(_permissions, null));
}

Future<_FakeCamera> _pumpScanner(WidgetTester t) async {
  final previous = MobileScannerPlatform.instance;
  final camera = _FakeCamera();
  MobileScannerPlatform.instance = camera;
  addTearDown(() => MobileScannerPlatform.instance = previous);
  await _pump(t, const BarcodeScannerPage());
  return camera;
}

Future<void> _tapScan(WidgetTester t) async {
  await t.tap(find.text('Scanner un produit'));
  await t.pump();
  await t.pump(const Duration(seconds: 1));
}

Future<void> _back(WidgetTester t) async {
  await t.tap(find.byIcon(Icons.arrow_back));
  await t.pump();
  await t.pump(const Duration(seconds: 1));
}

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

  testWidgets('suivi en erreur : « Réessayer » recharge', (t) async {
    const follow = (isBrand: true, value: 'Danone');
    var calls = 0;
    final sync = FakeSyncController();
    await t.pumpWidget(ProviderScope(
      overrides: [
        ...offlineTestOverrides(controller: sync),
        followRappelsProvider(follow).overrideWith((ref) async {
          calls++;
          if (calls == 1) throw Exception('boom');
          return (rappels: <Rappel>[], fromLocal: false);
        }),
      ],
      child: MaterialApp(
          theme: AppTheme.light,
          home: const FollowRappelsScreen(follow: follow, title: 'Danone')),
    ));
    await t.pump();
    await t.pump();
    final state = t.widget<StateMessage>(find.byType(StateMessage));
    expect(state.title, 'Impossible de charger les rappels');
    expect(state.message, _networkText);
    expect(state.icon, Icons.wifi_off_rounded);
    expect(state.isError, isTrue);
    expect(find.textContaining('boom'), findsNothing);

    await t.tap(find.text('Réessayer'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(sync.syncCalls, [true]);
    expect(calls, 2);
    expect(find.text('Aucun rappel trouvé pour ce suivi'), findsOneWidget);
    await _drain(t);
  });

  testWidgets('recherche en erreur : contrat commun', (t) async {
    await http.runWithClient(() async {
      await _pump(t, const SearchScreen(initialQuery: 'lait'));
      await t.pump(const Duration(seconds: 1));
      final state = t.widget<StateMessage>(find.byType(StateMessage));
      expect(state.title, 'Impossible de charger les résultats');
      expect(state.message, _networkText);
      expect(state.icon, Icons.wifi_off_rounded);
      expect(state.isError, isTrue);
      expect(state.actionLabel, 'Réessayer');
      await _drain(t);
    }, () => MockClient((_) async => throw http.ClientException('offline')));
  });

  testWidgets('abonnements illisibles : titre sans point', (t) async {
    SharedPreferences.setMockInitialValues({'subscription_brands': 12345});
    await http.runWithClient(() async {
      await _pump(t, const AlertesScreen());
      await t.tap(find.widgetWithText(Tab, 'Abonnements'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('Impossible de lire vos abonnements'), findsOneWidget);
      await _drain(t);
    }, _emptyApi);
  });

  for (final count in const [1, 0]) {
    testWidgets(
        "filtres seuls depuis l'historique : "
        '${count == 0 ? 'état vide' : 'résultats'} affichés', (t) async {
      SharedPreferences.setMockInitialValues({
        'search_history': <String>['ancienne recherche'],
      });
      await http.runWithClient(() async {
        await _pump(t, const SearchScreen());
        await t.tap(find.byType(TextField));
        await t.pump(const Duration(milliseconds: 100));
        expect(find.text('Recherches récentes'), findsOneWidget);

        await t.tap(find.byTooltip('Filtres'));
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        await t.tap(find.text('7 jours'));
        await t.pump();
        await t.tap(find.text('Appliquer les filtres'));
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 500));
        }

        expect(find.text('Recherches récentes'), findsNothing);
        if (count == 0) {
          expect(find.text('Aucun résultat'), findsOneWidget);
        } else {
          expect(find.byType(RappelCard), findsOneWidget);
        }
        await _drain(t);
      },
          () => MockClient((_) async => http.Response(
              count == 0
                  ? '{"results": []}'
                  : '{"results": [{"id": 1, "libelle": "Produit"}]}',
              200)));
    });
  }

  group('Scanner', () {
    const waiting = 'Scannez un code-barres pour vérifier les rappels';

    StateMessage errorState(WidgetTester t) {
      final state = t.widget<StateMessage>(find.byType(StateMessage));
      expect(state.isError, isTrue);
      expect(state.icon, Icons.error_outline);
      return state;
    }

    testWidgets('permission refusée, puis scan annulé', (t) async {
      var status = 0;
      _mockPermission(t, () => status);
      await _pumpScanner(t);
      expect(find.widgetWithText(AppCard, waiting), findsOneWidget);
      expect(find.byType(StateMessage), findsNothing);

      await _tapScan(t);
      final state = errorState(t);
      expect(state.title, 'Caméra non autorisée');
      expect(
          state.message,
          'Permission de la caméra refusée. Veuillez activer la caméra dans '
          "les paramètres de l'application.");
      expect(state.actionLabel, isNull);
      expect(find.text('Scanner un produit'), findsOneWidget);

      status = 1;
      await _tapScan(t);
      await _back(t);
      expect(find.byType(StateMessage), findsNothing);
      expect(find.widgetWithText(AppCard, 'Scan annulé'), findsOneWidget);
      await _drain(t);
    });

    testWidgets('échec du scan : texte fixe', (t) async {
      _mockPermission(t, () => 1);
      final camera = await _pumpScanner(t);
      camera.failure = StateError('detail technique');

      await _tapScan(t);

      final state = errorState(t);
      expect(state.title, 'Scan impossible');
      expect(state.message, 'Erreur lors du scan. Réessayez.');
      expect(find.textContaining('detail technique'), findsNothing);
      await _drain(t);
    });

    testWidgets('erreur de la caméra : état commun, sans consigne de visée',
        (t) async {
      _mockPermission(t, () => 1);
      final camera = await _pumpScanner(t);
      camera.failure = const MobileScannerException(
          errorCode: MobileScannerErrorCode.genericError);

      await _tapScan(t);

      expect(find.byType(ScannerCameraError), findsOneWidget);
      final state = errorState(t);
      expect(state.title, 'Caméra indisponible');
      expect(state.message, 'Revenez en arrière, puis réessayez.');
      expect(find.text('Placez le code-barres devant la caméra'), findsNothing);
      await _back(t);
      await _drain(t);
    });
  });
}
