// RappelListScreen : états loading (6 shimmers), error (Réessayer) et data.
// Les notifiers factices surchargent refresh() sans toucher à state (A2) :
// sinon le post-frame callback de _loadRappels écraserait l'état testé.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/screens/rappel_screen.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';

import 'helpers/offline_overrides.dart';

class _LoadingNotifier extends RappelNotifier {
  final Completer<List<Rappel>> never = Completer<List<Rappel>>();
  int refreshCalls = 0;

  @override
  Future<List<Rappel>> build() => never.future;

  @override
  Future<void> refresh(
      {String categoryKey = 'all', bool forceRefresh = false}) async {
    refreshCalls++;
  }
}

class _ErrorNotifier extends RappelNotifier {
  int refreshCalls = 0;

  @override
  Future<List<Rappel>> build() async => throw Exception('boom');

  @override
  Future<void> refresh(
      {String categoryKey = 'all', bool forceRefresh = false}) async {
    refreshCalls++;
  }
}

class _DataNotifier extends RappelNotifier {
  _DataNotifier(this.rappels);
  final List<Rappel> rappels;

  @override
  Future<List<Rappel>> build() async => rappels;

  @override
  Future<void> refresh(
      {String categoryKey = 'all', bool forceRefresh = false}) async {}

  void replace(List<Rappel> next) => state = AsyncData(next);
}

Future<void> _mount(WidgetTester tester, RappelNotifier notifier) async {
  await tester.pumpWidget(ProviderScope(
    // Riverpod 3 relance automatiquement un build en erreur : on le coupe
    // pour observer l'état error stable.
    retry: (_, __) => null,
    overrides: [
      ...offlineTestOverrides(),
      rappelServiceProvider.overrideWith(() => notifier),
    ],
    child: const MaterialApp(
      home: RappelListScreen(
          categoryKey: 'all', categoryTitle: 'Tous les rappels'),
    ),
  ));
}

Future<void> _drain(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 20));
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('loading : 6 shimmers et pas de bouton Réessayer', (tester) async {
    // Vue haute : la ListView est paresseuse, les 6 shimmers doivent tenir.
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _mount(tester, _LoadingNotifier());
    await tester.pump();
    await tester.pump();
    expect(find.byType(RappelCardShimmer), findsNWidgets(6));
    expect(find.text('Réessayer'), findsNothing);
    expect(tester.takeException(), isNull);
    await _drain(tester);
  });

  testWidgets('error : Réessayer affiché, le tap relance le chargement',
      (tester) async {
    final notifier = _ErrorNotifier();
    await _mount(tester, notifier);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Réessayer'), findsOneWidget);
    await tester.pump(kFadeDuration); // fin du fondu depuis le squelette
    expect(find.byType(RappelCardShimmer), findsNothing);
    expect(notifier.refreshCalls, 1);

    await tester.tap(find.text('Réessayer'));
    await tester.pump();
    expect(notifier.refreshCalls, 2);
    expect(tester.takeException(), isNull);
    await _drain(tester);
  });

  testWidgets('data : les libellés sont affichés', (tester) async {
    await _mount(
        tester,
        _DataNotifier(const [
          Rappel(id: 1, libelle: 'Yaourt', marqueProduit: 'Marque'),
          Rappel(id: 2, libelle: 'Fromage', marqueProduit: 'Marque'),
        ]));
    await tester.pumpAndSettle();
    expect(find.text('Yaourt'), findsOneWidget);
    expect(find.text('Fromage'), findsOneWidget);
    expect(find.text('Réessayer'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('data vide : aucune exception', (tester) async {
    await _mount(tester, _DataNotifier(const []));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Réessayer'), findsNothing);
  });

  // CR-01 : la page courante ne doit jamais dépasser la liste filtrée.
  List<Rappel> many() => [
        for (var i = 0; i < 15; i++)
          Rappel(
              id: i,
              libelle: i < 3 ? 'Yaourt $i' : 'Fromage $i',
              marqueProduit: 'Marque'),
      ];

  Future<void> goToPage2(WidgetTester tester, _DataNotifier notifier) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _mount(tester, notifier);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Page suivante'));
    await tester.pumpAndSettle();
    expect(find.text('Page 2 / 2'), findsOneWidget);
  }

  testWidgets('CR-01 : une recherche depuis la page 2 affiche ses résultats',
      (tester) async {
    await goToPage2(tester, _DataNotifier(many()));
    await tester.enterText(find.byType(TextField), 'yaourt');
    await tester.pumpAndSettle();
    expect(find.text('3 résultats'), findsOneWidget);
    expect(find.text('Yaourt 0'), findsOneWidget);
    expect(find.text('Yaourt 2'), findsOneWidget);
  });

  testWidgets('CR-01 : un rechargement plus court ramène à une page existante',
      (tester) async {
    final notifier = _DataNotifier(many());
    await goToPage2(tester, notifier);
    notifier.replace(many().sublist(0, 3));
    await tester.pumpAndSettle();
    expect(find.text('Yaourt 0'), findsOneWidget);
  });
}
