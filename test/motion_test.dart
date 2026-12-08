// POLISH-04 — animations sobres, coupées à la demande (D-04).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/follow_summary_provider.dart';
import 'package:vigiconso/screens/alertes_screen.dart';
import 'package:vigiconso/screens/follow_rappels_screen.dart';
import 'package:vigiconso/screens/search_screen.dart';
import 'package:vigiconso/screens/home_screen.dart';
import 'package:vigiconso/screens/onboarding_screen.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/widgets/pull_to_refresh.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
import 'package:vigiconso/widgets/state_fade.dart';

import 'helpers/fake_notifications.dart';
import 'helpers/main_screen_harness.dart';
import 'helpers/offline_overrides.dart';

/// Réglage iOS « Réduire les animations » : le framework ne raccourcit rien de
/// lui-même, tout ce que le test observe vient donc de l'application.
void _reduceMotion(WidgetTester t,
    {FakeAccessibilityFeatures features =
        const FakeAccessibilityFeatures(reduceMotion: true)}) {
  t.platformDispatcher.accessibilityFeaturesTestValue = features;
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Map<String, dynamic> _rappel(int id) => {
      'id': id,
      'libelle': 'Produit $id',
      'marque_produit': 'Marque',
      'categorie_produit': 'alimentation',
      'date_publication': '2026-12-01',
      'liens_vers_les_images':
          'https://img.example/a.jpg|https://img.example/b.jpg',
    };

Future<void> _pumpApp(WidgetTester t, Widget home) async {
  await t.pumpWidget(ProviderScope(
    overrides: [
      ...offlineTestOverrides(),
      fakeNotificationsOverride(FakeNotificationGateway()),
    ],
    child: MaterialApp(theme: AppTheme.light, home: home),
  ));
}

Future<void> _unmount(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 20));
}

Widget _twoPages() => MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: Column(
            children: [
              const Text('Page A'),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const Scaffold(body: Center(child: Text('Page B'))),
                  ),
                ),
                child: const Text('Ouvrir'),
              ),
            ],
          ),
        ),
      ),
    );

Widget _state(String key, String text) =>
    MaterialApp(home: StateFade(stateKey: key, child: Text(text)));

double _opacityOf(WidgetTester t, String text) => t
    .widget<FadeTransition>(find
        .ancestor(of: find.text(text), matching: find.byType(FadeTransition))
        .first)
    .opacity
    .value;

/// Les deux réglages ; seul le premier passe par MediaQuery.
const _settings = [
  ('Android', FakeAccessibilityFeatures(disableAnimations: true)),
  ('iOS', FakeAccessibilityFeatures(reduceMotion: true)),
];

void main() {
  setUpMainScreenTests();

  group('fondu entre états', () {
    testWidgets('changement d\'état : fondu de 200 ms', (t) async {
      await t.pumpWidget(_state('loading', 'ancien'));
      await t.pumpWidget(_state('data', 'nouveau'));
      await t.pump(const Duration(milliseconds: 100));
      expect(_opacityOf(t, 'nouveau'), inExclusiveRange(0, 1));
      expect(find.text('ancien'), findsOneWidget);
      await t.pump(const Duration(milliseconds: 110));
      await t.pump();
      expect(_opacityOf(t, 'nouveau'), 1);
      expect(find.text('ancien'), findsNothing);
    });

    testWidgets('nouvelles données, même état : aucun fondu', (t) async {
      await t.pumpWidget(_state('data', 'avant'));
      await t.pumpWidget(_state('data', 'après'));
      expect(find.text('avant'), findsNothing);
      expect(_opacityOf(t, 'après'), 1);
      expect(t.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('réduit : instantané', (t) async {
      _reduceMotion(t);
      await t.pumpWidget(_state('loading', 'ancien'));
      await t.pumpWidget(_state('data', 'nouveau'));
      await t.pump();
      expect(find.text('ancien'), findsNothing);
      expect(_opacityOf(t, 'nouveau'), 1);
    });

    testWidgets('états alternés pendant le fondu : aucune clé en double',
        (t) async {
      await t.pumpWidget(_state('a', 'a0'));
      for (final (i, key) in ['b', 'a', 'b', 'a'].indexed) {
        await t.pumpWidget(_state(key, '$key${i + 1}'));
        await t.pump(const Duration(milliseconds: 30));
        expect(t.takeException(), isNull);
      }
      await t.pumpAndSettle();
      expect(find.text('a4'), findsOneWidget);
      expect(find.byType(Text), findsOneWidget);
    });

    testWidgets('recherche : liste vidée pendant le fondu, sans exception',
        (t) async {
      await http.runWithClient(() async {
        await _pumpApp(t, const SearchScreen(initialQuery: 'produit'));
        await settle(t);
        expect(find.text('Produit 1'), findsOneWidget);
        await t.tap(find.byTooltip('Effacer'));
        await t.pump();
        // L'ancienne liste construit de nouvelles cartes pendant sa sortie.
        t.view.physicalSize = const Size(2400, 6000);
        addTearDown(t.view.reset);
        await t.pump(const Duration(milliseconds: 50));
        expect(t.takeException(), isNull);
        await settle(t);
        expect(find.text('Produit 1'), findsNothing);
        await _unmount(t);
      },
          () => MockClient((_) async => http.Response(
              jsonEncode({
                'results': [for (var i = 1; i <= 12; i++) _rappel(i)]
              }),
              200)));
    });

    testWidgets('liste d\'un suivi : pleine puis vide, actualisation conservée',
        (t) async {
      const follow = (isBrand: true, value: 'Marque');
      var rappels = [for (var i = 1; i <= 8; i++) Rappel.fromJson(_rappel(i))];
      final container = ProviderContainer(overrides: [
        ...offlineTestOverrides(),
        followRappelsProvider(follow)
            .overrideWith((ref) async => (rappels: rappels, fromLocal: false)),
      ]);
      addTearDown(container.dispose);
      await t.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const FollowRappelsScreen(follow: follow, title: 'Marque'),
        ),
      ));
      await settle(t);
      expect(find.text('Produit 1'), findsOneWidget);

      rappels = [];
      container.invalidate(followRappelsProvider(follow));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(t.takeException(), isNull);
      await settle(t);
      expect(find.text('Aucun rappel trouvé pour ce suivi'), findsOneWidget);
      expect(find.text('Produit 1'), findsNothing);

      // Le fondu est sous « tirer pour actualiser », qui répond toujours.
      expect(
          find.descendant(
              of: find.byType(PullToRefresh), matching: find.byType(StateFade)),
          findsOneWidget);
      rappels = [Rappel.fromJson(_rappel(9))];
      await t.fling(find.text('Aucun rappel trouvé pour ce suivi'),
          const Offset(0, 400), 1000);
      await settle(t);
      await settle(t);
      expect(find.text('Produit 9'), findsOneWidget);
      await _unmount(t);
    });
  });

  group('cœur de la fiche', () {
    Future<void> openDetails(WidgetTester t, {required bool favorite}) async {
      SharedPreferences.setMockInitialValues({
        if (favorite) 'favorites': jsonEncode([_rappel(1)]),
      });
      await _pumpApp(t, RappelDetailsPage(rappel: _rappel(1)));
      await t.pump();
      await t.pump();
    }

    Finder heart(IconData icon) => find.descendant(
        of: find.byType(AppBar), matching: find.byIcon(icon));

    testWidgets('lecture initiale : aucune animation', (t) async {
      await openDetails(t, favorite: true);
      expect(heart(Icons.favorite), findsOneWidget);
      expect(heart(Icons.favorite_border), findsNothing);
      await _unmount(t);
    });

    testWidgets('au toucher : échelle et fondu', (t) async {
      await openDetails(t, favorite: false);
      await t.tap(find.byTooltip('Ajouter aux favoris'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      final scale = t.widget<ScaleTransition>(find
          .ancestor(
              of: heart(Icons.favorite),
              matching: find.byType(ScaleTransition))
          .first);
      expect(scale.scale.value, inExclusiveRange(0.8, 1));
      await t.pump(const Duration(milliseconds: 300));
      expect(scale.scale.value, 1);
      expect(heart(Icons.favorite_border), findsNothing);
      await _unmount(t);
    });

    testWidgets('au toucher, réduit : instantané', (t) async {
      _reduceMotion(t);
      await openDetails(t, favorite: false);
      await t.tap(find.byTooltip('Ajouter aux favoris'));
      await t.pump();
      await t.pump();
      expect(heart(Icons.favorite), findsOneWidget);
      expect(heart(Icons.favorite_border), findsNothing);
      await _unmount(t);
    });
  });

  group('règle de réduction', () {
    for (final (name, features, expected) in [
      ('aucun réglage', const FakeAccessibilityFeatures(), false),
      (
        'animations désactivées',
        const FakeAccessibilityFeatures(disableAnimations: true),
        true
      ),
      (
        'réduire les animations',
        const FakeAccessibilityFeatures(reduceMotion: true),
        true
      ),
    ]) {
      testWidgets(name, (t) async {
        _reduceMotion(t, features: features);
        late bool reduced;
        await t.pumpWidget(MaterialApp(
          home: Builder(builder: (context) {
            reduced = reduceMotionOf(context);
            return const SizedBox();
          }),
        ));
        expect(reduced, expected);
      });
    }
  });

  group('transitions de page', () {
    const platforms = TargetPlatformVariant(
        {TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.windows});

    testWidgets('réduit : aucune page ne bouge, ouverture et retour',
        (t) async {
      _reduceMotion(t);
      await t.pumpWidget(_twoPages());
      final pageA = t.getTopLeft(find.text('Page A'));

      await t.tap(find.text('Ouvrir'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      final during = t.getTopLeft(find.text('Page B'));
      expect(t.getTopLeft(find.text('Page A', skipOffstage: false)), pageA);
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.text('Page B')), during);

      t.state<NavigatorState>(find.byType(Navigator)).pop();
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(t.getTopLeft(find.text('Page A')), pageA);
      // La page quittée n'est plus à l'écran dès le début du retour.
      final leaving = find.text('Page B').hitTestable();
      expect(leaving, findsNothing);
      await t.pumpAndSettle();
      expect(find.text('Page B'), findsNothing);
    }, variant: platforms);

    testWidgets('normal : la page poussée est animée', (t) async {
      await t.pumpWidget(_twoPages());
      await t.tap(find.text('Ouvrir'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      final during = t.getTopLeft(find.text('Page B'));
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.text('Page B')), isNot(during));
    }, variant: platforms);

    testWidgets('réduit : le geste de retour iOS reste possible', (t) async {
      _reduceMotion(t);
      await t.pumpWidget(_twoPages());
      await t.tap(find.text('Ouvrir'));
      await t.pumpAndSettle();
      await t.dragFrom(const Offset(5, 300), const Offset(600, 0));
      await t.pumpAndSettle();
      expect(find.text('Page B'), findsNothing);
      expect(find.text('Page A'), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  group('squelettes', () {
    Widget skeleton() => MaterialApp(
        theme: AppTheme.light,
        home: const ShimmerLoading(
            child: ShimmerBox(width: 100, height: 20)));

    testWidgets('réduit : statique, aucun ticker', (t) async {
      _reduceMotion(t);
      await t.pumpWidget(skeleton());
      await t.pump();
      expect(find.byType(ShaderMask), findsNothing);
      expect(find.byType(ShimmerBox), findsOneWidget);
      expect(t.binding.hasScheduledFrame, isFalse);
    });

    for (final (platform, features) in _settings) {
      testWidgets('réglage $platform changé à l\'écran : arrêt puis relance',
          (t) async {
        await t.pumpWidget(skeleton());
        await t.pump(const Duration(milliseconds: 100));
        expect(find.byType(ShaderMask), findsOneWidget);
        expect(t.binding.hasScheduledFrame, isTrue);

        _reduceMotion(t, features: features);
        await t.pump();
        await t.pump();
        expect(find.byType(ShaderMask), findsNothing);
        expect(t.binding.hasScheduledFrame, isFalse);

        t.platformDispatcher.clearAccessibilityFeaturesTestValue();
        await t.pump();
        await t.pump(const Duration(milliseconds: 100));
        expect(find.byType(ShaderMask), findsOneWidget);
        expect(t.binding.hasScheduledFrame, isTrue);
      });
    }
  });

  group('défilements et indicateurs', () {
    Future<void> scrollToTop(WidgetTester t, void Function(double) check) async {
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await http.runWithClient(() async {
        await _pumpApp(t, const HomeScreen());
        await settle(t);
        final position = t
            .state<ScrollableState>(find
                .descendant(
                    of: find.byType(CustomScrollView),
                    matching: find.byType(Scrollable))
                .first)
            .position;
        position.jumpTo(position.maxScrollExtent);
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        expect(position.pixels, greaterThan(300));
        await t.tap(find.byTooltip('Revenir en haut'));
        await t.pump();
        check(position.pixels);
        await settle(t);
        expect(position.pixels, 0);
        await _unmount(t);
      },
          () => MockClient((_) async => http.Response(
              jsonEncode({
                'results': [for (var i = 1; i <= 5; i++) _rappel(i)]
              }),
              200)));
    }

    testWidgets('« Revenir en haut » réduit : saut direct', (t) async {
      _reduceMotion(t);
      await scrollToTop(t, (pixels) => expect(pixels, 0));
    });

    testWidgets('« Revenir en haut » normal : défilement', (t) async {
      await scrollToTop(t, (pixels) => expect(pixels, greaterThan(0)));
    });

    testWidgets('onboarding réduit : « Suivant » saute, points instantanés',
        (t) async {
      _reduceMotion(t);
      await _pumpApp(t, const OnboardingScreen());
      final page = t.widget<PageView>(find.byType(PageView)).controller!;
      await t.tap(find.text('Suivant'));
      await t.pump();
      expect(page.page, 1);
      for (final dot in t.widgetList<AnimatedContainer>(
          find.byType(AnimatedContainer))) {
        expect(dot.duration, Duration.zero);
      }
    });

    testWidgets('onboarding normal : 300 ms et 250 ms', (t) async {
      await _pumpApp(t, const OnboardingScreen());
      final page = t.widget<PageView>(find.byType(PageView)).controller!;
      await t.tap(find.text('Suivant'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(page.page, inExclusiveRange(0, 1));
      await t.pump(const Duration(milliseconds: 220));
      expect(page.page, 1);
      expect(
          t
              .widget<AnimatedContainer>(find.byType(AnimatedContainer).first)
              .duration,
          const Duration(milliseconds: 250));
    });

    for (final reduced in [true, false]) {
      testWidgets('points de la fiche, réduit : $reduced', (t) async {
        if (reduced) _reduceMotion(t);
        await _pumpApp(t, RappelDetailsPage(rappel: _rappel(1)));
        await t.pump();
        final dots = t.widgetList<AnimatedContainer>(
            find.byType(AnimatedContainer));
        expect(dots, isNotEmpty);
        for (final dot in dots) {
          expect(
              dot.duration,
              reduced ? Duration.zero : const Duration(milliseconds: 250));
        }
        await _unmount(t);
      });
    }

    testWidgets('onglets d\'Alertes réduits : bascule instantanée', (t) async {
      _reduceMotion(t);
      await http.runWithClient(() async {
        await _pumpApp(t, const AlertesScreen());
        await settle(t);
        await t.tap(find.text('Abonnements'));
        await t.pump();
        final controller = t.widget<TabBar>(find.byType(TabBar)).controller!;
        expect(controller.animation!.value, 1);
        await t.pump();
        expect(t.getTopLeft(find.byType(SwitchListTile)).dx, lessThan(400));
        await _unmount(t);
      }, () => MockClient((_) async => http.Response('{"results": []}', 200)));
    });

    for (final (platform, features) in _settings) {
      testWidgets('onglets d\'Alertes : le réglage $platform garde l\'onglet',
          (t) async {
        SharedPreferences.setMockInitialValues({});
        await http.runWithClient(() async {
          await _pumpApp(t, const AlertesScreen());
          await settle(t);
          await t.tap(find.text('Abonnements'));
          await settle(t);
          TabController controller() =>
              t.widget<TabBar>(find.byType(TabBar)).controller!;
          expect(controller().animationDuration, kTabScrollDuration);

          _reduceMotion(t, features: features);
          await settle(t);
          expect(controller().index, 1);
          expect(controller().animationDuration, Duration.zero);
          expect(find.byType(SwitchListTile), findsOneWidget);

          t.platformDispatcher.clearAccessibilityFeaturesTestValue();
          await settle(t);
          expect(controller().index, 1);
          expect(controller().animationDuration, kTabScrollDuration);
          expect(t.takeException(), isNull);
          await _unmount(t);
        },
            () => MockClient(
                (_) async => http.Response('{"results": []}', 200)));
      });
    }
  });
}
