// HomeScreen : états loading, error et data, ordre des blocs, interactions
// (recherche, scan, notifications) et actualisation.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/screens/barcode_scanner.dart';
import 'package:vigiconso/screens/home_screen.dart';
import 'package:vigiconso/screens/search_screen.dart';
import 'package:vigiconso/services/alerts_notifier.dart';
import 'package:vigiconso/services/sync_service.dart';
import 'package:vigiconso/widgets/home/latest_alert_card.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';

import 'helpers/fake_notifications.dart';
import 'helpers/offline_overrides.dart';
import 'helpers/subscription_seed.dart';
import 'helpers/test_database.dart';

const _errorText = 'Impossible de charger les alertes';

Map<String, dynamic> _rec(int id, String libelle) => {
      'id': id,
      'date_publication': '2026-11-20',
      'marque_produit': 'Marque$id',
      'categorie_produit': 'alimentation',
      'libelle': libelle,
    };

/// Synchro qui reste en cours tant que le test ne la termine pas.
class _BlockingSyncController extends FakeSyncController {
  Completer<SyncResult> pending = Completer<SyncResult>();

  @override
  Future<SyncResult> sync({bool force = false}) {
    syncCalls.add(force);
    return pending.future;
  }
}

Future<LocalRappelStore> _seeded(List<Map<String, dynamic>> r) async {
  final s = LocalRappelStore(newTestDatabase());
  await s.replaceSnapshot(
      records: r,
      gtinsByRecallId: const {},
      syncedAtUtc: DateTime.utc(2026, 12, 1));
  return s;
}

Future<void> _pumpHome(WidgetTester t, Size size,
    {LocalRappelStore? store,
    FakeNotificationGateway? gateway,
    FakeSyncController? controller}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [
      ...offlineTestOverrides(store: store, controller: controller),
      fakeNotificationsOverride(
          gateway ?? FakeNotificationGateway(subscribed: true)),
    ],
    child: const MaterialApp(home: HomeScreen()),
  ));
  await t.pump(const Duration(milliseconds: 100));
}

/// Démonte l'accueil et purge les Timers restants (shimmer, requêtes).
Future<void> _drain(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 20));
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    newAlertsNotifier.value = 0;
  });

  for (final size in const [Size(800, 600), Size(1280, 720)]) {
    final w = size.width.toInt();

    testWidgets('loading : shimmers affichés en attendant la requête ($w px)',
        (t) async {
      final pending = Completer<http.Response>();
      await http.runWithClient(() async {
        await _pumpHome(t, size);
        expect(find.byType(RappelCardShimmer), findsWidgets);
        expect(find.text(_errorText), findsNothing);
        expect(t.takeException(), isNull);
        pending.complete(http.Response('{"results": []}', 200));
        await t.pump(const Duration(milliseconds: 100));
        await _drain(t);
      }, () => MockClient((_) => pending.future));
    });

    testWidgets('error : message affiché quand le chargement lève ($w px)',
        (t) async {
      // getUnreadCount lève sur une valeur d'un autre type.
      SharedPreferences.setMockInitialValues({'read_rappels': 12345});
      final store = await _seeded([_rec(1, 'Rappel de test')]);
      await http.runWithClient(() async {
        // Vue haute : la liste est paresseuse.
        await _pumpHome(t, Size(size.width, 1600), store: store);
        await t.pump(const Duration(milliseconds: 200));
        expect(find.text(_errorText), findsOneWidget);
        expect(find.text('Vérifiez votre connexion, puis réessayez.'),
            findsOneWidget);
        // Erreur confinée au bloc des dernières alertes.
        expect(find.byKey(const Key('home-search-field')), findsOneWidget);
        expect(find.text('Mes alertes suivies'), findsOneWidget);
        expect(find.text('Catégories'), findsOneWidget);
        expect(t.takeException(), isNull);
        await _drain(t);
      }, () => MockClient((_) async => http.Response('{"results": []}', 200)));
    });

    testWidgets('data : le libellé du rappel est visible ($w px)', (t) async {
      final store = await _seeded([_rec(1, 'Rappel de test')]);
      await http.runWithClient(() async {
        await _pumpHome(t, size, store: store);
        await t.pump(const Duration(milliseconds: 200));
        expect(find.textContaining('Rappel de test'), findsWidgets);
        expect(find.text(_errorText), findsNothing);
        expect(t.takeException(), isNull);
        await _drain(t);
      }, () => MockClient((_) async => http.Response('{"results": []}', 200)));
    });
  }

  const tall = Size(800, 1600);
  const unavailable =
      'Compteurs indisponibles. Tirez vers le bas pour réessayer.';
  http.Client emptyApi() =>
      MockClient((_) async => http.Response('{"results": []}', 200));
  double top(WidgetTester t, String text) => t.getTopLeft(find.text(text)).dy;

  Future<void> pull(WidgetTester t) async {
    // Départ sur un titre : un fling synthétique parti d'un bouton n'arme pas
    // l'indicateur.
    await t.fling(find.text('Dernières alertes'), const Offset(0, 400), 1000);
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('panne réseau sans données : erreur, pas « aucune alerte »',
      (t) async {
    await http.runWithClient(() async {
      await _pumpHome(t, tall);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(_errorText), findsOneWidget);
      expect(find.text('Aucune alerte disponible'), findsNothing);
      await _drain(t);
    }, () => MockClient((_) async => http.Response('panne', 500)));
  });

  testWidgets('actualisation en échec : les cartes restent, signalées',
      (t) async {
    const stale = 'Alertes non actualisées. Tirez vers le bas pour réessayer.';
    var down = false;
    await http.runWithClient(() async {
      await _pumpHome(t, tall);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(LatestAlertCard), findsOneWidget);
      expect(find.text(stale), findsNothing);
      down = true;
      await pull(t);
      expect(find.byType(LatestAlertCard), findsOneWidget);
      expect(find.text(stale), findsOneWidget);
      expect(find.text(_errorText), findsNothing);
      down = false;
      await t.tap(find.text('Rafraîchir'));
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(stale), findsNothing);
      expect(find.byType(LatestAlertCard), findsOneWidget);
      await _drain(t);
    },
        () => MockClient((_) async => down
            ? http.Response('panne', 500)
            : http.Response(
                '{"results": [{"id": 1, "libelle": "Rappel reseau"}]}', 200)));
  });

  testWidgets('5 cartes au plus, dans l\'ordre de la base', (t) async {
    final store = await _seeded([
      for (var i = 1; i <= 7; i++)
        {..._rec(i, 'Libelle$i'), 'date_publication': '2026-11-1$i'},
    ]);
    await http.runWithClient(() async {
      await _pumpHome(t, tall, store: store);
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byType(LatestAlertCard), findsNWidgets(5));
      expect([
        for (final c in t.widgetList<LatestAlertCard>(
            find.byType(LatestAlertCard)))
          c.rappel['libelle']
      ], [
        'Libelle7',
        'Libelle6',
        'Libelle5',
        'Libelle4',
        'Libelle3'
      ]);
      expect(newAlertsNotifier.value, 5);
      expect(find.textContaining('nouvelles alertes depuis'), findsNothing);
      expect(find.textContaining('v1.1.0'), findsNothing);
      expect(find.textContaining('Fonctionnalit'), findsNothing);
      await _drain(t);
    }, emptyApi);
  });

  testWidgets('notifications activées : pas de carte', (t) async {
    await http.runWithClient(() async {
      await _pumpHome(t, tall);
      await t.pump(const Duration(milliseconds: 200));
      expect(find.text('Catégories'), findsOneWidget);
      expect(find.text('Alertes instantanées'), findsNothing);
      await _drain(t);
    }, emptyApi);
  });

  testWidgets('notifications désactivées : blocs dans l\'ordre, carte en bas',
      (t) async {
    final store = await _seeded([_rec(1, 'Rappel de test')]);
    await http.runWithClient(() async {
      await _pumpHome(t, tall,
          store: store, gateway: FakeNotificationGateway());
      await t.pump(const Duration(milliseconds: 200));
      expect(top(t, 'Mes alertes suivies'),
          lessThan(top(t, 'Dernières alertes')));
      expect(top(t, 'Dernières alertes'), lessThan(top(t, 'Catégories')));
      expect(top(t, 'Catégories'), lessThan(top(t, 'Alertes instantanées')));
      await _drain(t);
    }, emptyApi);
  });

  for (final accepted in const [true, false]) {
    testWidgets('activation ${accepted ? 'acceptée' : 'refusée'}', (t) async {
      final gateway = FakeNotificationGateway(subscribeResult: accepted);
      await http.runWithClient(() async {
        await _pumpHome(t, tall, gateway: gateway);
        await t.pump(const Duration(milliseconds: 200));
        await t.tap(find.text('Activer les notifications'));
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        expect(gateway.subscribeCalls, 1);
        expect(find.text('Alertes instantanées'),
            accepted ? findsNothing : findsOneWidget);
        expect(
            find.text(accepted
                ? 'Notifications activées. Réglage disponible dans l\'onglet Alertes.'
                : 'Notifications non activées. Vérifiez les réglages de votre appareil.'),
            findsOneWidget);
        await _drain(t);
      }, emptyApi);
    });
  }

  testWidgets('recherche : saisie vide ignorée', (t) async {
    await http.runWithClient(() async {
      await _pumpHome(t, tall);
      await t.enterText(find.byKey(const Key('home-search-field')), '   ');
      await t.testTextInput.receiveAction(TextInputAction.search);
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(SearchScreen), findsNothing);
      await _drain(t);
    }, emptyApi);
  });

  testWidgets('recherche : ouvre SearchScreen puis vide le champ', (t) async {
    await http.runWithClient(() async {
      await _pumpHome(t, tall);
      await t.enterText(find.byKey(const Key('home-search-field')), ' lait ');
      await t.testTextInput.receiveAction(TextInputAction.search);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(t.widget<SearchScreen>(find.byType(SearchScreen)).initialQuery,
          'lait');
      final field = t.widget<TextField>(find.byKey(
          const Key('home-search-field'),
          skipOffstage: false));
      expect(field.controller!.text, isEmpty);
      await _drain(t);
    }, emptyApi);
  });

  testWidgets('scan : ouvre BarcodeScannerPage', (t) async {
    await http.runWithClient(() async {
      await _pumpHome(t, tall);
      await t.tap(find.byTooltip('Scanner un code-barres'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(BarcodeScannerPage), findsOneWidget);
      await _drain(t);
    }, emptyApi);
  });

  testWidgets('tirer vers le bas relance des compteurs en erreur sans synchro',
      (t) async {
    SharedPreferences.setMockInitialValues(
        subscriptionPrefs(brands: ['Marque1']));
    var down = true;
    // Le contrôleur factice n'émet aucun tick de succès, comme une synchro
    // échouée : seul l'accueil peut relancer les compteurs.
    final controller = FakeSyncController();
    await http.runWithClient(() async {
      await _pumpHome(t, tall, controller: controller);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(unavailable), findsOneWidget);
      down = false;
      await pull(t);
      expect(controller.syncCalls, [true]);
      expect(find.text(unavailable), findsNothing);
      await _drain(t);
    },
        () => MockClient((_) async => down
            ? http.Response('panne', 500)
            : http.Response('{"results": []}', 200)));
  });

  testWidgets('« Rafraîchir » relit des abonnements illisibles', (t) async {
    SharedPreferences.setMockInitialValues({'subscription_brands': 12345});
    await http.runWithClient(() async {
      await _pumpHome(t, tall);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(unavailable), findsOneWidget);
      SharedPreferences.setMockInitialValues(
          subscriptionPrefs(brands: ['MarqueSuivie']));
      await t.tap(find.text('Rafraîchir'));
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(unavailable), findsNothing);
      expect(find.text('MarqueSuivie'), findsOneWidget);
      await _drain(t);
    }, emptyApi);
  });

  testWidgets('défiler puis remonter ne recharge pas les suivis', (t) async {
    SharedPreferences.setMockInitialValues(
        subscriptionPrefs(brands: ['MarqueSuivie']));
    final store = await _seeded(
        [for (var i = 1; i <= 5; i++) _rec(i, 'Libelle$i')]);
    var requests = 0;
    await http.runWithClient(() async {
      await _pumpHome(t, const Size(400, 600),
          store: store, gateway: FakeNotificationGateway());
      await t.pump(const Duration(milliseconds: 300));
      final before = requests;
      expect(before, greaterThan(0));
      final position =
          t.state<ScrollableState>(find.byType(Scrollable).first).position;
      position.jumpTo(position.maxScrollExtent);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byTooltip('Revenir en haut'), findsOneWidget);
      position.jumpTo(0);
      await t.pump(const Duration(milliseconds: 300));
      expect(requests, before);
      await _drain(t);
    },
        () => MockClient((_) async {
              requests++;
              return http.Response('{"results": []}', 200);
            }));
  });

  final refreshButton = find.ancestor(
      of: find.text('Rafraîchir'), matching: find.bySubtype<TextButton>());
  final refreshSpinner = find.descendant(
      of: refreshButton, matching: find.byType(CircularProgressIndicator));
  bool refreshEnabled(WidgetTester t) =>
      t.widget<TextButton>(refreshButton).onPressed != null;

  for (final failure in const [false, true]) {
    testWidgets(
        '« Rafraîchir » bloqué pendant la synchro, libéré après '
        '${failure ? 'un échec' : 'un succès'}', (t) async {
      final controller = _BlockingSyncController();
      await http.runWithClient(() async {
        await _pumpHome(t, tall, controller: controller);
        await t.pump(const Duration(milliseconds: 300));
        expect(refreshEnabled(t), isTrue);
        expect(refreshSpinner, findsNothing);

        await t.tap(find.text('Rafraîchir'));
        await t.pump();
        expect(refreshEnabled(t), isFalse);
        expect(refreshSpinner, findsOneWidget);

        await t.tap(find.text('Rafraîchir'));
        await t.pump();
        expect(controller.syncCalls, [true]);

        if (failure) {
          controller.pending.completeError(StateError('synchro en panne'));
        } else {
          controller.pending.complete(const SyncResult(success: true));
        }
        await t.pump(const Duration(milliseconds: 300));
        await t.pump(const Duration(milliseconds: 300));
        expect(t.takeException(), isNull);
        expect(refreshEnabled(t), isTrue);
        expect(refreshSpinner, findsNothing);
        await _drain(t);
      }, emptyApi);
    });
  }

  testWidgets('tirer vers le bas ne bloque pas « Rafraîchir »', (t) async {
    final controller = _BlockingSyncController();
    await http.runWithClient(() async {
      await _pumpHome(t, tall, controller: controller);
      await t.pump(const Duration(milliseconds: 300));
      await pull(t);
      expect(controller.syncCalls, [true]);
      expect(refreshEnabled(t), isTrue);
      controller.pending.complete(const SyncResult(success: true));
      await t.pump(const Duration(seconds: 1));
      expect(refreshEnabled(t), isTrue);
      expect(refreshSpinner, findsNothing);
      await _drain(t);
    }, emptyApi);
  });
}
