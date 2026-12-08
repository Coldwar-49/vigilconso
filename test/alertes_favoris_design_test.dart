// SCRN-03 : Fil, abonnements et favoris au nouveau design.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/models/subscriptions.dart';
import 'package:vigiconso/providers/favorites_provider.dart';
import 'package:vigiconso/providers/mes_alertes_provider.dart';
import 'package:vigiconso/providers/subscription_provider.dart';
import 'package:vigiconso/screens/alertes_screen.dart';
import 'package:vigiconso/screens/favorites_screen.dart';
import 'package:vigiconso/screens/mes_alertes_screen.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/favorites_service.dart';
import 'package:vigiconso/widgets/pull_to_refresh.dart';
import 'package:vigiconso/widgets/rappel_card.dart';

import 'helpers/fake_notifications.dart';
import 'helpers/offline_overrides.dart';
import 'helpers/subscription_seed.dart';

const _rappels = [
  Rappel(id: 1, libelle: 'Yaourt A', marqueProduit: 'Danone'),
  Rappel(id: 2, libelle: 'Yaourt B', marqueProduit: 'Danone'),
];

class _Subs extends SubscriptionNotifier {
  @override
  Future<Subscriptions> build() async =>
      const Subscriptions(brands: ['Danone'], categories: []);
}

/// Catégories en mémoire : le service réel appelle OneSignal.
class _MemorySubs extends SubscriptionNotifier {
  static List<String> categories = [];

  @override
  Future<Subscriptions> build() async =>
      Subscriptions(brands: const [], categories: categories);

  @override
  Future<void> addCategory(String categoryKey) async {
    categories = [...categories, categoryKey];
    ref.invalidateSelf();
  }

  @override
  Future<void> removeCategory(String categoryKey) async {
    categories = [...categories]..remove(categoryKey);
    ref.invalidateSelf();
  }
}

class _FailingOnceSubs extends SubscriptionNotifier {
  static int builds = 0;

  @override
  Future<Subscriptions> build() async {
    if (builds++ == 0) throw Exception('boom');
    return const Subscriptions(brands: [], categories: []);
  }
}

Future<void> _pumpFil(
  WidgetTester t, {
  FakeSyncController? controller,
  Future<List<Rappel>> Function()? fetch,
  SubscriptionNotifier Function() subs = _Subs.new,
}) async {
  SharedPreferences.setMockInitialValues({});
  await t.pumpWidget(ProviderScope(
    overrides: [
      ...offlineTestOverrides(controller: controller),
      subscriptionProvider.overrideWith(subs),
      if (fetch != null) alertesRappelsProvider.overrideWith((ref) => fetch()),
    ],
    child: const MaterialApp(home: Scaffold(body: MesAlertesScreen())),
  ));
  await t.pumpAndSettle();
}

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(360, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> _pumpAbonnements(
  WidgetTester t, {
  List<String> brands = const [],
  SubscriptionNotifier Function()? subs,
  double textScale = 1,
}) async {
  SharedPreferences.setMockInitialValues(subscriptionPrefs(brands: brands));
  await t.pumpWidget(ProviderScope(
    overrides: [
      ...offlineTestOverrides(),
      fakeNotificationsOverride(FakeNotificationGateway()),
      if (subs != null) subscriptionProvider.overrideWith(subs),
      mesAlertesProvider.overrideWith((ref) => const AsyncValue.data([])),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const AlertesScreen(),
    ),
  ));
  await t.pump();
  await t.tap(find.text('Abonnements'));
  await t.pumpAndSettle();
}

Finder _cardOf(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(AppCard));

class _FailingOnceFavorites extends FavoritesNotifier {
  static int builds = 0;

  @override
  Future<List<Rappel>> build() async {
    if (builds++ == 0) throw Exception('boom');
    return const [];
  }
}

Future<void> _pumpFavoris(
  WidgetTester t, {
  List<Rappel> favorites = _rappels,
  FavoritesNotifier Function()? notifier,
}) async {
  _phone(t);
  SharedPreferences.setMockInitialValues({
    'favorites': jsonEncode([for (final r in favorites) r.toJson()]),
  });
  await t.pumpWidget(ProviderScope(
    overrides: [
      ...offlineTestOverrides(),
      if (notifier != null) favoritesProvider.overrideWith(notifier),
    ],
    child: MaterialApp(theme: AppTheme.light, home: const FavoritesScreen()),
  ));
  await t.pumpAndSettle();
}

void _expectFilError() {
  expect(find.text('Impossible de charger les rappels'), findsOneWidget);
  expect(
      find.text('Vérifiez votre connexion, puis réessayez.'), findsOneWidget);
  expect(find.text('Réessayer'), findsOneWidget);
  expect(find.textContaining('boom'), findsNothing);
  expect(find.textContaining('Exception'), findsNothing);
  expect(find.textContaining('Erreur :'), findsNothing);
}

void main() {
  // Sans police chargée, le moteur de test prend 1 em par caractère.
  setUpAll(() async {
    final loader = FontLoader('Inter');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Inter-$w.ttf'));
    }
    await loader.load();
  });

  group('Fil', () {
    testWidgets('erreur : texte fixe et « Réessayer » qui recharge',
        (t) async {
      var down = true;
      await _pumpFil(t, fetch: () async {
        if (down) throw Exception('boom');
        return _rappels;
      });
      _expectFilError();

      down = false;
      await t.tap(find.text('Réessayer'));
      await t.pumpAndSettle();

      expect(find.byType(RappelCard), findsNWidgets(2));
    });

    testWidgets('abonnements illisibles : « Réessayer » les relit', (t) async {
      _FailingOnceSubs.builds = 0;
      await _pumpFil(t, subs: _FailingOnceSubs.new);
      _expectFilError();

      await t.tap(find.text('Réessayer'));
      await t.pumpAndSettle();

      expect(_FailingOnceSubs.builds, 2);
      expect(find.text('Aucun rappel pour vos abonnements'), findsOneWidget);
    });

    testWidgets('vide hors ligne : le geste depuis le haut relance la synchro',
        (t) async {
      final sync = FakeSyncController();
      await _pumpFil(t, controller: sync, fetch: () async => const []);
      ProviderScope.containerOf(t.element(find.byType(MesAlertesScreen)))
          .read(filFromLocalProvider.notifier)
          .set(true);
      await t.pumpAndSettle();

      final top = t.getTopLeft(find.byType(PullToRefresh));
      await t.dragFrom(top + const Offset(8, 8), const Offset(0, 400));
      await t.pumpAndSettle();

      expect(sync.syncCalls, [true]);
    });

    testWidgets('cartes séparées de 8 px, marge horizontale 16', (t) async {
      _phone(t);
      await _pumpFil(t, fetch: () async => _rappels);

      final first = t.getRect(find.byType(RappelCard).first);
      final second = t.getRect(find.byType(RappelCard).last);
      expect(second.top - first.bottom, 8);
      expect(first.left, 16);
      expect(360 - first.right, 16);
    });
  });

  group('Abonnements', () {
    testWidgets('interrupteur, puis marques, puis catégories', (t) async {
      _phone(t);
      await _pumpAbonnements(t);

      double top(String text) => t.getTopLeft(find.text(text)).dy;
      expect(top('Notifications des rappels'), lessThan(top('Marques suivies')));
      expect(top('Marques suivies'), lessThan(top('Catégories suivies')));
      expect(find.byType(SectionHeader), findsNWidgets(2));
      expect(_cardOf('Marques suivies'), findsOneWidget);
      expect(_cardOf('Catégories suivies'), findsOneWidget);
      expect(find.byTooltip('Ajouter une marque'), findsOneWidget);
      expect(find.text('Aucune marque suivie.'), findsOneWidget);
    });

    testWidgets('« Ajouter une marque » aligné à droite de la carte',
        (t) async {
      _phone(t);
      await _pumpAbonnements(t);

      final card = t.getRect(_cardOf('Marques suivies'));
      final button =
          t.getRect(find.widgetWithIcon(IconButton, Icons.add));
      expect(button.right, closeTo(card.right - 16, 1));
    });

    testWidgets('deux marques : deux suppressions et un séparateur',
        (t) async {
      _phone(t);
      await _pumpAbonnements(t, brands: ['Danone', 'Samsung']);

      expect(find.byTooltip('Ne plus suivre'), findsNWidgets(2));
      expect(
          find.descendant(
              of: _cardOf('Marques suivies'), matching: find.byType(Divider)),
          findsOneWidget);
      expect(find.text('Aucune marque suivie.'), findsNothing);
    });

    testWidgets('une puce de catégorie ajoute puis retire', (t) async {
      _phone(t);
      _MemorySubs.categories = [];
      await _pumpAbonnements(t, subs: _MemorySubs.new);
      final chip = find.byType(FilterChip).first;

      await t.tap(chip);
      await t.pumpAndSettle();
      expect(_MemorySubs.categories, hasLength(1));

      await t.tap(chip);
      await t.pumpAndSettle();
      expect(_MemorySubs.categories, isEmpty);
    });

    testWidgets('lecture en erreur : « Réessayer » relit les abonnements',
        (t) async {
      _phone(t);
      _FailingOnceSubs.builds = 0;
      await _pumpAbonnements(t, subs: _FailingOnceSubs.new);
      expect(find.text('Impossible de lire vos abonnements.'), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);

      await t.tap(find.text('Réessayer'));
      await t.pumpAndSettle();

      expect(_FailingOnceSubs.builds, 2);
      expect(find.text('Marques suivies'), findsOneWidget);
    });

    testWidgets('360 dp à 200 % : aucune exception', (t) async {
      _phone(t);
      await _pumpAbonnements(t,
          brands: ['Une marque au nom particulièrement long'], textScale: 2);
      await t.drag(find.byType(ListView).last, const Offset(0, -600));
      await t.pumpAndSettle();

      expect(t.takeException(), isNull);
    });
  });

  group('Favoris', () {
    testWidgets('liste de cartes partagées, sans « NON LU »', (t) async {
      await _pumpFavoris(t);

      expect(find.byType(RappelCard), findsNWidgets(2));
      expect(find.byType(GridView), findsNothing);
      expect(find.text('NON LU'), findsNothing);
      expect(find.text('Mes favoris (2)'), findsOneWidget);
      expect(t.widget<AppBar>(find.byType(AppBar)).backgroundColor, isNull);
      final hearts = find.byTooltip('Retirer des favoris');
      expect(hearts, findsNWidgets(2));
      final size =
          t.getSize(find.widgetWithIcon(IconButton, Icons.favorite).first);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets('le cœur retire le favori', (t) async {
      await _pumpFavoris(t);

      await t.tap(find.byTooltip('Retirer des favoris').first);
      await t.pumpAndSettle();

      expect(find.text('Retiré des favoris'), findsOneWidget);
      expect(find.byType(RappelCard), findsOneWidget);
      expect(await FavoritesService.getFavorites(), hasLength(1));
    });

    testWidgets('toucher la carte ouvre la fiche', (t) async {
      await _pumpFavoris(t);

      await t.tap(find.text('Yaourt A'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));

      expect(find.byType(RappelDetailsPage), findsOneWidget);
    });

    testWidgets('« Tout supprimer » : confirmation destructive', (t) async {
      await _pumpFavoris(t);

      await t.tap(find.byTooltip('Tout supprimer'));
      await t.pumpAndSettle();
      expect(find.text('Vider les favoris'), findsOneWidget);
      expect(
          find.text(
              'Supprimer tous vos favoris ? Cette action est définitive.'),
          findsOneWidget);
      final button = t.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Supprimer'));
      expect(button.style?.backgroundColor?.resolve({}),
          AppTheme.light.colorScheme.error);

      await t.tap(find.text('Annuler'));
      await t.pumpAndSettle();
      expect(await FavoritesService.getFavorites(), hasLength(2));

      await t.tap(find.byTooltip('Tout supprimer'));
      await t.pumpAndSettle();
      await t.tap(find.text('Supprimer'));
      await t.pumpAndSettle();
      expect(await FavoritesService.getFavorites(), isEmpty);
      expect(find.text('Aucun favori pour le moment'), findsOneWidget);
      expect(find.text('Ajoutez des rappels depuis leur page détail.'),
          findsOneWidget);
    });

    testWidgets('erreur de lecture : distincte du vide, « Réessayer »',
        (t) async {
      _FailingOnceFavorites.builds = 0;
      await _pumpFavoris(t, notifier: _FailingOnceFavorites.new);

      expect(find.text('Impossible de lire vos favoris'), findsOneWidget);
      expect(find.text('Réessayez.'), findsOneWidget);
      expect(find.textContaining('Aucun favori'), findsNothing);
      expect(find.textContaining('Exception'), findsNothing);

      await t.tap(find.text('Réessayer'));
      await t.pumpAndSettle();
      expect(find.text('Aucun favori pour le moment'), findsOneWidget);
    });
  });
}
