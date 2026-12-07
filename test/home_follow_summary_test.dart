// Tests widget du résumé « Mes alertes suivies » (HOME-04, D-08 à D-11).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/follow_summary_provider.dart';
import 'package:vigiconso/providers/navigation_provider.dart';
import 'package:vigiconso/screens/follow_rappels_screen.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/widgets/home/follow_summary_section.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/subscription_seed.dart';

const _unavailable =
    'Compteurs indisponibles. Tirez vers le bas pour réessayer.';

FollowSummaryLine _line(
  String label, {
  int order = 0,
  bool isBrand = true,
  int? unread,
  bool loading = false,
  bool error = false,
  bool fromLocal = false,
}) =>
    FollowSummaryLine(
      follow: (isBrand: isBrand, value: label),
      label: label,
      order: order,
      unread: unread,
      loading: loading,
      error: error,
      fromLocal: fromLocal,
    );

AsyncValue<FollowSummary> _data(List<FollowSummaryLine> lines) =>
    AsyncData(FollowSummary(sortFollowLines(lines)));

Widget _app(
  ProviderContainer container, {
  ThemeData? theme,
  double textScale = 1,
}) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(
          body: SingleChildScrollView(child: FollowSummarySection()),
        ),
      ),
    );

ProviderContainer _container(List<Override> overrides) {
  final container = ProviderContainer(
      overrides: [...offlineTestOverrides(), ...overrides]);
  addTearDown(container.dispose);
  return container;
}

Future<ProviderContainer> _pumpSummary(
  WidgetTester t,
  AsyncValue<FollowSummary> value,
) async {
  final container =
      _container([followSummaryProvider.overrideWith((ref) => value)]);
  await t.pumpWidget(_app(container));
  await t.pump();
  return container;
}

/// Laisse finir une transition de page sans pumpAndSettle.
Future<void> _transition(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(seconds: 1));
  await t.pump();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('format et libellés des compteurs', () {
    expect(formatUnreadCount(0), '0');
    expect(formatUnreadCount(99), '99');
    expect(formatUnreadCount(100), '99+');
    expect(unreadSemantics('Danone', 0), 'Danone, aucun rappel non lu');
    expect(unreadSemantics('Danone', 1), 'Danone, 1 rappel non lu');
    expect(unreadSemantics('Danone', 5), 'Danone, 5 rappels non lus');
  });

  testWidgets('3 lignes au plus, dans l\'ordre du tri', (t) async {
    await _pumpSummary(
        t,
        _data([
          _line('Danone', unread: 2),
          _line('Alimentation', order: 1, isBrand: false, unread: 5),
          _line('Bébé et enfant', order: 2, isBrand: false, unread: 0),
          _line('Lu', order: 3, unread: 1),
        ]));

    double y(String s) => t.getTopLeft(find.text(s)).dy;
    expect(find.text('Mes alertes suivies'), findsOneWidget);
    expect(y('Alimentation'), lessThan(y('Danone')));
    expect(y('Danone'), lessThan(y('Lu')));
    expect(find.text('Bébé et enfant'), findsNothing);
    expect(find.text('Voir tout'), findsOneWidget);
  });

  testWidgets('au-delà de 99 : « 99+ »', (t) async {
    await _pumpSummary(t, _data([_line('Danone', unread: 150)]));

    expect(find.text('99+'), findsOneWidget);
  });

  testWidgets('sans suivi : invitation', (t) async {
    await _pumpSummary(t, _data([]));

    expect(find.text('Suivez vos marques'), findsOneWidget);
    expect(
      find.text('Retrouvez ici les rappels des marques et catégories '
          'qui vous concernent.'),
      findsOneWidget,
    );
    expect(find.text('Choisir mes marques'), findsOneWidget);
    expect(find.text('Voir tout'), findsNothing);
  });

  testWidgets('lecture des abonnements : squelette, pas d\'invitation',
      (t) async {
    await _pumpSummary(t, const AsyncLoading());

    expect(find.byType(ShimmerBox), findsAtLeastNWidgets(3));
    expect(find.text('Suivez vos marques'), findsNothing);
  });

  testWidgets('compteur en chargement : indicateur, pas de pastille',
      (t) async {
    await _pumpSummary(t, _data([_line('Danone', loading: true)]));

    expect(find.text('Danone'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(AppBadge), findsNothing);
  });

  testWidgets('compteur en erreur : « — », jamais 0', (t) async {
    await _pumpSummary(t, _data([_line('Danone', error: true)]));

    expect(find.text('—'), findsOneWidget);
    expect(find.text(_unavailable), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });

  testWidgets('compteur non actualisé : compte gardé et mention', (t) async {
    final semantics = t.ensureSemantics();
    await _pumpSummary(
        t, _data([_line('Danone', unread: 0, error: true)]));

    expect(find.text('0'), findsOneWidget);
    expect(
        find.text(
            'Compteurs non actualisés. Tirez vers le bas pour réessayer.'),
        findsOneWidget);
    expect(find.text(_unavailable), findsNothing);
    expect(
        find.bySemanticsLabel('Danone, aucun rappel non lu, non actualisé'),
        findsOneWidget);
    semantics.dispose();
  });

  testWidgets('hors ligne : mention des 30 jours', (t) async {
    await _pumpSummary(
        t, _data([_line('Danone', unread: 0, fromLocal: true)]));

    expect(find.text(kOfflineLimitText), findsOneWidget);
  });

  testWidgets('abonnements illisibles : indisponible, pas d\'invitation',
      (t) async {
    await _pumpSummary(t, AsyncError(Exception('prefs'), StackTrace.empty));

    expect(find.text(_unavailable), findsOneWidget);
    expect(find.text('Suivez vos marques'), findsNothing);
    expect(find.textContaining('Exception'), findsNothing);
  });

  testWidgets('« Voir tout » et « Choisir mes marques » ouvrent Alertes',
      (t) async {
    var container =
        await _pumpSummary(t, _data([_line('Danone', unread: 1)]));
    await t.tap(find.text('Voir tout'));
    expect(container.read(navigationProvider).tab, kAlertesTabIndex);
    expect(container.read(navigationProvider).alertesSubTab, AlertesSubTab.fil);

    await t.pumpWidget(const SizedBox());
    container = await _pumpSummary(t, _data([]));
    await t.tap(find.text('Choisir mes marques'));
    expect(container.read(navigationProvider).tab, kAlertesTabIndex);
    expect(container.read(navigationProvider).alertesSubTab,
        AlertesSubTab.abonnements);
  });

  testWidgets('libellé sémantique de la ligne', (t) async {
    final handle = t.ensureSemantics();
    await _pumpSummary(t, _data([_line('Danone', unread: 2)]));

    expect(find.bySemanticsLabel('Danone, 2 rappels non lus'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('compteur = « NON LU » de la liste, et diminue après lecture',
      (t) async {
    SharedPreferences.setMockInitialValues(
        subscriptionPrefs(brands: ['Danone']));
    const Follow danone = (isBrand: true, value: 'Danone');
    final container = _container([
      followRappelsProvider(danone).overrideWith((ref) async => (
            rappels: const [
              Rappel(id: 1, libelle: 'Yaourt A', marqueProduit: 'Danone'),
              Rappel(id: 2, libelle: 'Yaourt B', marqueProduit: 'Danone'),
            ],
            fromLocal: false,
          )),
    ]);
    await t.pumpWidget(_app(container));
    await _transition(t);
    expect(find.widgetWithText(AppBadge, '2'), findsOneWidget);

    await t.tap(find.text('Danone'));
    await _transition(t);
    expect(find.byType(FollowRappelsScreen), findsOneWidget);
    expect(find.text('NON LU'), findsNWidgets(2));

    await t.tap(find.byType(RappelCard).first);
    await _transition(t);
    expect(find.byType(RappelDetailsPage), findsOneWidget);

    final navigator = t.state<NavigatorState>(find.byType(Navigator));
    navigator.pop();
    await _transition(t);
    expect(find.text('NON LU'), findsOneWidget);
    navigator.pop();
    await _transition(t);

    expect(find.byType(FollowRappelsScreen), findsNothing);
    expect(find.widgetWithText(AppBadge, '1'), findsOneWidget);
  });

  testWidgets('320 px et texte x2, clair et sombre : aucun débordement',
      (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final longName = 'Marque ' * 8 + 'abcd'; // 60 caractères
    expect(longName, hasLength(60));

    for (final theme in [AppTheme.light, AppTheme.dark]) {
      for (final value in [
        _data([
          _line(longName, unread: 150, fromLocal: true),
          _line('alimentation', order: 1, isBrand: false, error: true),
        ]),
        _data([]),
      ]) {
        await t.pumpWidget(const SizedBox());
        final container =
            _container([followSummaryProvider.overrideWith((ref) => value)]);
        await t.pumpWidget(_app(container, theme: theme, textScale: 2.0));
        await t.pump();
        expect(t.takeException(), isNull);
      }
    }
  });
}
