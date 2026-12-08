// Phase 09-05 — recherche au nouveau design.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/screens/search_screen.dart';
import 'package:vigiconso/services/search_history_service.dart';
import 'package:vigiconso/widgets/filter_panel.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
import 'package:vigiconso/widgets/state_message.dart';

import 'helpers/offline_overrides.dart';

http.Response _results(int count) => http.Response(
      jsonEncode({
        'results': [
          for (var i = 1; i <= count; i++)
            {
              'id': i,
              'libelle': 'Produit $i',
              'marque_produit': i == 1 ? 'Danone' : 'Autre',
              'date_publication': '2026-11-2$i',
              'categorie_produit': 'alimentation',
            },
        ],
      }),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

http.Client _client(int count) => MockClient((_) async => _results(count));

/// Préférences avec un filtre de marque actif (« Danone »).
Map<String, Object> _brandFilter() => {
      'active_filters':
          jsonEncode(FilterState.empty.copyWith(brandKeyword: 'Danone').toJson()),
    };

Future<void> _pump(
  WidgetTester t, {
  Size size = const Size(360, 800),
  double textScale = 1,
  ThemeData? theme,
  bool pushed = false,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: offlineTestOverrides(
        controller: FakeSyncController(
            SyncStatus(lastSuccessAt: DateTime.utc(2026, 12, 1)))),
    child: MaterialApp(
      theme: theme ?? AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      // Écran poussé : le bouton retour réduit la place du champ.
      initialRoute: pushed ? '/recherche' : '/',
      routes: {
        '/': (_) => pushed ? const Scaffold() : const SearchScreen(),
        if (pushed) '/recherche': (_) => const SearchScreen(),
      },
    ),
  ));
  await t.pumpAndSettle();
}

Future<void> _search(WidgetTester t, String q) async {
  await t.enterText(find.byType(TextField), q);
  await t.testTextInput.receiveAction(TextInputAction.search);
  await t.pump(const Duration(milliseconds: 100));
  await t.pump(const Duration(milliseconds: 100));
  await t.pump(const Duration(seconds: 1));
}

Future<void> _drain(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 20));
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    // Sans police chargée, le moteur de test prend 1 em par caractère.
    final loader = FontLoader('Inter');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Inter-$w.ttf'));
    }
    await loader.load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('barre et résultats', () {
    testWidgets('texte indicatif court, non tronqué à 360 dp', (t) async {
      await _pump(t, pushed: true);
      final hint = find.text('Produit ou marque...');
      expect(hint, findsOneWidget);
      final paragraph = t.renderObject<RenderParagraph>(
          find.descendant(of: hint, matching: find.byType(RichText)));
      expect(paragraph.size.width + 0.5,
          greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity)));
      await _drain(t);
    });

    testWidgets('sans filtre actif : point masqué', (t) async {
      await _pump(t);
      final badge = find.ancestor(
          of: find.byIcon(Icons.tune), matching: find.byType(Badge));
      expect(badge, findsOneWidget);
      expect(t.widget<Badge>(badge).isLabelVisible, isFalse);
      await _drain(t);
    });

    testWidgets('filtre actif : point sans libellé en primary', (t) async {
      SharedPreferences.setMockInitialValues(_brandFilter());
      await _pump(t);
      final badge = t.widget<Badge>(find.ancestor(
          of: find.byIcon(Icons.tune), matching: find.byType(Badge)));
      expect(badge.isLabelVisible, isTrue);
      expect(badge.label, isNull);
      expect(badge.backgroundColor, AppTheme.light.colorScheme.primary);
      await _drain(t);
    });

    testWidgets('chargement : squelettes partagés', (t) async {
      final response = Completer<http.Response>();
      await http.runWithClient(() async {
        await _pump(t);
        await t.enterText(find.byType(TextField), 'lait');
        await t.testTextInput.receiveAction(TextInputAction.search);
        await t.pump(const Duration(milliseconds: 100));
        await t.pump(const Duration(milliseconds: 400));
        expect(find.byType(RappelCardShimmer), findsWidgets);
        response.complete(_results(1));
        await t.pump(const Duration(milliseconds: 100));
        await t.pump(const Duration(seconds: 1));
        expect(find.byType(RappelCardShimmer), findsNothing);
        await _drain(t);
      }, () => MockClient((_) => response.future));
    });

    testWidgets('compteur au singulier', (t) async {
      await http.runWithClient(() async {
        await _pump(t);
        await _search(t, 'produit');
        expect(find.text('1 résultat'), findsOneWidget);
        await _drain(t);
      }, () => _client(1));
    });

    testWidgets('résultats masqués par un filtre : n / total', (t) async {
      SharedPreferences.setMockInitialValues(_brandFilter());
      await http.runWithClient(() async {
        await _pump(t);
        await _search(t, 'produit');
        expect(find.text('1 / 3 résultats'), findsOneWidget);
        await _drain(t);
      }, () => _client(3));
    });

    testWidgets('360 dp et 200 % avec filtre : aucun débordement', (t) async {
      SharedPreferences.setMockInitialValues(_brandFilter());
      await http.runWithClient(() async {
        await _pump(t, textScale: 2);
        await _search(t, 'produit');
        expect(find.text('1 / 3 résultats'), findsOneWidget);
        expect(t.takeException(), isNull);
        await _drain(t);
      }, () => _client(3));
    });

    testWidgets('360 dp : tri à droite, cartes marge 16 et écart 8',
        (t) async {
      await http.runWithClient(() async {
        await _pump(t);
        await _search(t, 'produit');
        final chip = t.getRect(find.widgetWithText(AppChip, 'Ancien'));
        expect(chip.right, closeTo(360 - AppSpacing.lg, 1));
        final first = t.getRect(find.byType(RappelCard).at(0));
        final second = t.getRect(find.byType(RappelCard).at(1));
        expect(first.left, AppSpacing.lg);
        expect(first.right, 360 - AppSpacing.lg);
        expect(second.top - first.bottom, closeTo(AppSpacing.sm, 0.1));
        await _drain(t);
      }, () => _client(3));
    });

    testWidgets('écran large : contenu centré et limité à 640', (t) async {
      await http.runWithClient(() async {
        await _pump(t, size: const Size(1000, 800));
        await _search(t, 'produit');
        final card = t.getRect(find.byType(RappelCard).first);
        expect(card.width, 640 - 2 * AppSpacing.lg);
        expect(card.center.dx, 500);
        await _drain(t);
      }, () => _client(3));
    });
  });

  group('retrait des filtres, champ vide', () {
    Future<void> openPanelAndTap(WidgetTester t, String button) async {
      await t.tap(find.byIcon(Icons.tune));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text(button));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(seconds: 1));
    }

    Future<void> filterOnlySearch(WidgetTester t) async {
      SharedPreferences.setMockInitialValues(_brandFilter());
      await _pump(t, size: const Size(800, 1600));
      await openPanelAndTap(t, 'Appliquer les filtres');
    }

    Future<void> expectCleared(WidgetTester t) async {
      expect(find.textContaining('résultat'), findsNothing);
      expect(find.byType(RappelCard), findsNothing);
      expect(find.text('Aucune recherche récente'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('active_filters'), isNull);
    }

    testWidgets('dernière puce retirée : résultats et préférence effacés',
        (t) async {
      await http.runWithClient(() async {
        await filterOnlySearch(t);
        expect(find.text('1 / 3 résultats'), findsOneWidget);
        await t.tap(find.byTooltip('Delete'));
        await t.pump(const Duration(milliseconds: 100));
        await t.pump(const Duration(seconds: 1));
        await expectCleared(t);
        await _drain(t);
      }, () => _client(3));
    });

    testWidgets('Réinitialiser : résultats effacés', (t) async {
      await http.runWithClient(() async {
        await filterOnlySearch(t);
        expect(find.text('1 / 3 résultats'), findsOneWidget);
        await openPanelAndTap(t, 'Réinitialiser');
        await expectCleared(t);
        await _drain(t);
      }, () => _client(3));
    });

    testWidgets('Réinitialiser pendant le chargement : réponse ignorée',
        (t) async {
      final response = Completer<http.Response>();
      await http.runWithClient(() async {
        await filterOnlySearch(t);
        expect(find.byType(RappelCardShimmer), findsWidgets);
        await openPanelAndTap(t, 'Réinitialiser');
        response.complete(_results(3));
        await t.pump(const Duration(milliseconds: 100));
        await t.pump(const Duration(seconds: 1));
        await expectCleared(t);
        await _drain(t);
      }, () => MockClient((_) => response.future));
    });
  });

  group('historique et états', () {
    Map<String, Object> history() => {
          'search_history': <String>['lait', 'velo'],
        };

    Future<List<String>> stored() => SearchHistoryService.getHistory();

    testWidgets('historique vide : état partagé', (t) async {
      await _pump(t);
      expect(find.widgetWithText(StateMessage, 'Aucune recherche récente'),
          findsOneWidget);
      expect(find.text('Vos recherches apparaîtront ici.'), findsOneWidget);
      await _drain(t);
    });

    testWidgets('historique : en-tête de section et recherche au toucher',
        (t) async {
      SharedPreferences.setMockInitialValues(history());
      await http.runWithClient(() async {
        await _pump(t);
        expect(find.widgetWithText(SectionHeader, 'Recherches récentes'),
            findsOneWidget);
        await t.tap(find.text('velo'));
        await t.pump(const Duration(milliseconds: 100));
        await t.pump(const Duration(seconds: 1));
        expect(find.text('1 résultat'), findsOneWidget);
        await _drain(t);
      }, () => _client(1));
    });

    testWidgets('historique : copie dans la recherche', (t) async {
      SharedPreferences.setMockInitialValues(history());
      await _pump(t);
      await t.tap(find.byTooltip('Copier dans la recherche').last);
      await t.pump();
      expect(t.widget<TextField>(find.byType(TextField)).controller!.text,
          'velo');
      expect(find.text('Recherches récentes'), findsOneWidget);
      await _drain(t);
    });

    testWidgets('effacement : Confirmer ? en rouge vide l\'historique',
        (t) async {
      SharedPreferences.setMockInitialValues(history());
      await _pump(t);
      await t.tap(find.text("Effacer l'historique"));
      await t.pump();
      final confirm = find.text('Confirmer ?');
      expect(find.ancestor(of: confirm, matching: find.byType(Wrap)),
          findsWidgets);
      final style = DefaultTextStyle.of(t.element(confirm)).style;
      expect(style.color, AppTheme.light.colorScheme.error);
      expect(find.text('Annuler'), findsOneWidget);
      expect(await stored(), ['lait', 'velo']);
      await t.tap(confirm);
      await t.pumpAndSettle();
      expect(await stored(), isEmpty);
      expect(find.text('Aucune recherche récente'), findsOneWidget);
      await _drain(t);
    });

    testWidgets('effacement : Annuler garde l\'historique', (t) async {
      SharedPreferences.setMockInitialValues(history());
      await _pump(t);
      await t.tap(find.text("Effacer l'historique"));
      await t.pump();
      await t.tap(find.text('Annuler'));
      await t.pump();
      expect(find.text('Confirmer ?'), findsNothing);
      expect(await stored(), ['lait', 'velo']);
      await _drain(t);
    });

    testWidgets('effacement : retour après 3 s sans action', (t) async {
      SharedPreferences.setMockInitialValues(history());
      await _pump(t);
      await t.tap(find.text("Effacer l'historique"));
      await t.pump();
      await t.pump(const Duration(seconds: 2));
      expect(find.text('Confirmer ?'), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Confirmer ?'), findsNothing);
      expect(find.text("Effacer l'historique"), findsOneWidget);
      expect(await stored(), ['lait', 'velo']);
      await _drain(t);
    });

    for (final (name, theme) in [
      ('clair', AppTheme.light),
      ('sombre', AppTheme.dark),
    ]) {
      testWidgets('confirmation à 360 dp et 200 %, thème $name', (t) async {
        SharedPreferences.setMockInitialValues(history());
        await _pump(t, textScale: 2, theme: theme);
        await t.tap(find.text("Effacer l'historique"));
        await t.pump();
        expect(t.takeException(), isNull);
        for (final label in ['Confirmer ?', 'Annuler']) {
          final rect = t.getRect(find.text(label));
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(360));
          expect(find.text(label).hitTestable(), findsOneWidget);
        }
        await _drain(t);
      });
    }

    testWidgets('aucun résultat en ligne : état partagé', (t) async {
      await http.runWithClient(() async {
        await _pump(t);
        await _search(t, 'zzz');
        expect(find.widgetWithText(StateMessage, 'Aucun résultat'),
            findsOneWidget);
        expect(
            find.text('Aucun rappel ne correspond à votre recherche. '
                "Essayez d'autres mots-clés ou supprimez des filtres."),
            findsOneWidget);
        await _drain(t);
      }, () => _client(0));
    });

    testWidgets('erreur : texte fixe et Réessayer relance', (t) async {
      var calls = 0;
      await http.runWithClient(() async {
        await _pump(t);
        await _search(t, 'lait');
        final state = t.widget<StateMessage>(find.byType(StateMessage));
        expect(state.isError, isTrue);
        expect(find.text('Impossible de charger les résultats'),
            findsOneWidget);
        expect(find.text('Vérifiez votre connexion, puis réessayez.'),
            findsOneWidget);
        expect(find.textContaining('Exception'), findsNothing);
        expect(find.textContaining('offline'), findsNothing);
        final before = calls;
        await t.tap(find.text('Réessayer'));
        await t.pump(const Duration(milliseconds: 100));
        await t.pump(const Duration(seconds: 1));
        expect(calls, before + 1);
        await _drain(t);
      },
          () => MockClient((_) async {
                calls++;
                throw http.ClientException('offline');
              }));
    });

    http.Client offline(void Function() onCall) => MockClient((_) async {
          onCall();
          throw http.ClientException('offline');
        });

    testWidgets("WR-04 : Effacer quitte l'état d'erreur", (t) async {
      await http.runWithClient(() async {
        await _pump(t);
        await _search(t, 'lait');
        expect(find.text('Réessayer'), findsOneWidget);
        await t.tap(find.byTooltip('Effacer'));
        await t.pump();
        await t.pump(kFadeDuration * 2); // fin du fondu
        expect(find.text('Réessayer'), findsNothing);
        expect(find.text('Recherches récentes'), findsOneWidget);
        await _drain(t);
      }, () => offline(() {}));
    });

    testWidgets("WR-04 : vider le champ au clavier quitte l'erreur", (t) async {
      await http.runWithClient(() async {
        await _pump(t);
        await _search(t, 'lait');
        expect(find.text('Réessayer'), findsOneWidget);
        await t.enterText(find.byType(TextField), '');
        await t.pump();
        await t.pump(kFadeDuration * 2); // fin du fondu
        expect(find.text('Réessayer'), findsNothing);
        await _drain(t);
      }, () => offline(() {}));
    });

    testWidgets('WR-04 : Réessayer relance une recherche par filtres seuls',
        (t) async {
      SharedPreferences.setMockInitialValues(_brandFilter());
      var calls = 0;
      await http.runWithClient(() async {
        await _pump(t, size: const Size(800, 1600));
        await t.tap(find.byTooltip('Filtres (actifs)'));
        await t.pumpAndSettle();
        await t.tap(find.text('Appliquer les filtres'));
        await t.pump(const Duration(milliseconds: 100));
        await t.pump(const Duration(seconds: 1));
        expect(find.text('Réessayer'), findsOneWidget);
        final before = calls;
        await t.tap(find.text('Réessayer'));
        await t.pump(const Duration(milliseconds: 100));
        await t.pump(const Duration(seconds: 1));
        expect(calls, before + 1);
        await _drain(t);
      }, () => offline(() => calls++));
    });
  });
}
