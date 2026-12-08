// POLISH-03 — chaque écran à 360x640, texte à 100 % puis 200 % : aucun
// débordement et guides d'accessibilité respectés, jusqu'en bas du défilement.
// À 100 % les cibles sont les plus petites, à 200 % la place manque.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/app_theme.dart';
import 'package:vigiconso/design/widgets/risk_badge.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/follow_summary_provider.dart';
import 'package:vigiconso/providers/navigation_provider.dart';
import 'package:vigiconso/screens/about_screen.dart';
import 'package:vigiconso/screens/barcode_scanner.dart';
import 'package:vigiconso/screens/categories_screen.dart';
import 'package:vigiconso/screens/contact_screen.dart';
import 'package:vigiconso/screens/follow_rappels_screen.dart';
import 'package:vigiconso/screens/main_screen.dart';
import 'package:vigiconso/screens/onboarding_screen.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/screens/rappel_screen.dart';
import 'package:vigiconso/screens/search_screen.dart';
import 'package:vigiconso/widgets/filter_panel.dart';

import 'helpers/fake_notifications.dart';
import 'helpers/main_screen_harness.dart';
import 'helpers/offline_overrides.dart';
import 'helpers/subscription_seed.dart';

const _longTitle = 'Fromage au lait cru à pâte pressée non cuite affiné en '
    'cave pendant douze mois, vendu à la coupe et préemballé';
const _longBrand =
    'Les Fromageries Artisanales Réunies des Hautes Vallées de Savoie';
const _longRisk = 'listeria monocytogenes (agent responsable de la listériose)'
    '|salmonella spp (agent responsable de la salmonellose)';
const _longText = 'Ne plus consommer le produit, le détruire ou le rapporter '
    'au point de vente pour obtenir un remboursement complet';

Map<String, dynamic> _rappel(int id) => {
      'id': id,
      'libelle': '$_longTitle ($id)',
      'marque_produit': _longBrand,
      'categorie_produit': 'alimentation',
      'sous_categorie_produit': 'lait et produits laitiers réfrigérés',
      'date_publication': DateTime.now()
          .subtract(Duration(days: id % 5))
          .toIso8601String()
          .substring(0, 10),
      'date_debut_commercialisation': '2026-10-01',
      'date_date_fin_commercialisation': '2026-11-30',
      'risques_encourus': _longRisk,
      'motif_rappel': _longText,
      'description_complementaire_risque': _longText,
      'conduites_a_tenir_par_le_consommateur': '$_longText|$_longText',
      'preconisations_sanitaires': '$_longText¤$_longText',
      'modeles_ou_references': 'Référence FR-73-065-001-CE lot 2026-11-A',
      'identification_produits': '3017620422003\$LOT-2026-11-A\$date de '
          'durabilité minimale\$2026-12-31',
      'distributeurs': _longText,
      'numero_contact': '01 23 45 67 89',
      'modalites_de_compensation': 'Remboursement',
      'liens_vers_les_images':
          'https://img.example/a.jpg|https://img.example/b.jpg',
      'lien_vers_la_fiche_rappel':
          'https://rappel.conso.gouv.fr/fiche-rappel/$id/Interne',
      'lien_vers_affichette_pdf': 'https://rappel.conso.gouv.fr/pdf/$id',
      'lien_vers_la_liste_des_produits':
          'https://rappel.conso.gouv.fr/liste/$id',
    };

final _rappels = [for (var i = 1; i <= 12; i++) _rappel(i)];

final _synced = SyncStatus(lastSuccessAt: DateTime.utc(2026, 12, 1));

Map<String, Object> _seed() => {
      ...subscriptionPrefs(
        brands: [_longBrand],
        categories: ['alimentation', 'equipements_communication'],
      ),
      'favorites': jsonEncode(_rappels.take(3).toList()),
      'search_history': [_longTitle, 'yaourt'],
    };

double _scale = 2.0;

/// Défauts relevés pendant un test : débordements et guides non respectés.
class _Audit {
  _Audit(this.t);

  final WidgetTester t;
  final Set<String> problems = {};

  /// Plus grande taille vue pour chaque nœud, toutes positions confondues.
  final Map<int, Size> _largest = {};

  /// Cibles jugées trop petites à au moins une position, par nœud.
  final Map<int, String> _small = {};

  /// Un nœud rogné par un en-tête épinglé ou une barre basse paraît trop petit
  /// à certaines positions : seul compte celui qui n'atteint jamais 48 dp.
  Iterable<String> get tooSmall => [
        for (final entry in _small.entries)
          if (_largest[entry.key]!.width < 48 - 0.01 ||
              _largest[entry.key]!.height < 48 - 0.01)
            entry.value,
      ];

  void _measure(SemanticsNode node) {
    final seen = _largest[node.id] ?? Size.zero;
    _largest[node.id] = Size(math.max(seen.width, node.rect.width),
        math.max(seen.height, node.rect.height));
    node.visitChildren((child) {
      _measure(child);
      return true;
    });
  }

  Future<void> check(String step) async {
    final Object? exception = t.takeException();
    if (exception != null) problems.add('[$step] $exception');
    _measure(
        t.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
    final labels = await labeledTapTargetGuideline.evaluate(t);
    if (!labels.passed) problems.add('[$step] ${labels.reason}');
    final sizes = await androidTapTargetGuideline.evaluate(t);
    if (sizes.passed) return;
    // Un défaut par nœud, le motif commençant par « SemanticsNode#id ».
    for (final reason in sizes.reason!.split(RegExp(r'(?=SemanticsNode#)'))) {
      final id = RegExp(r'^SemanticsNode#(\d+)').firstMatch(reason)?.group(1);
      if (id != null) _small[int.parse(id)] = '[$step] $reason';
    }
  }

  /// Vérifie l'écran, puis chaque position de chaque zone défilante.
  Future<void> screen(String name) async {
    await check(name);
    final scrollables = t
        .stateList<ScrollableState>(find.byType(Scrollable))
        .toList(growable: false);
    for (final scrollable in scrollables) {
      if (!scrollable.mounted) continue;
      final position = scrollable.position;
      if (!position.hasContentDimensions) continue;
      final start = position.pixels;
      // Borne : une liste paresseuse affine son étendue en défilant.
      for (var i = 0; i < 200; i++) {
        if (!scrollable.mounted) break;
        if (position.pixels >= position.maxScrollExtent) break;
        position.jumpTo(math.min(
            position.pixels + position.viewportDimension / 8,
            position.maxScrollExtent));
        await t.pump(const Duration(milliseconds: 300));
        await check('$name, défilé');
      }
      if (scrollable.mounted) {
        position.jumpTo(start);
        await t.pump(const Duration(milliseconds: 300));
      }
    }
  }
}

/// Monte [home] à 360x640, texte à l'échelle courante, puis joue [body].
Future<void> _audit(
  WidgetTester t,
  Widget home,
  Future<void> Function(_Audit audit, ProviderContainer container) body, {
  SyncStatus? status,
  Map<String, Object>? prefs,
  List<Map<String, dynamic>>? results,
}) async {
  SharedPreferences.setMockInitialValues(prefs ?? _seed());
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  // Barre d'état : sans elle, les guides ignorent les cibles collées au bord.
  t.view.padding = const FakeViewPadding(top: 24);
  addTearDown(t.view.reset);
  final semantics = t.ensureSemantics();
  final container = ProviderContainer(overrides: [
    ...offlineTestOverrides(controller: FakeSyncController(status ?? _synced)),
    fakeNotificationsOverride(FakeNotificationGateway()),
    followRappelsProvider((isBrand: true, value: _longBrand))
        .overrideWith((ref) async => (
              rappels: [for (final r in _rappels) Rappel.fromJson(r)],
              fromLocal: false,
            )),
  ]);
  addTearDown(container.dispose);

  final audit = _Audit(t);
  // Le détail des erreurs de mise en page nomme le widget fautif.
  final details = <String>[];
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (d) {
    details.add(d.toString());
    originalOnError!(d);
  };
  final data = results ?? _rappels;
  try {
    await http.runWithClient(() async {
      await t.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('fr', 'FR')],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(_scale)),
            child: child!,
          ),
          home: home,
        ),
      ));
      await settle(t);
      await body(audit, container);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 20));
    },
        () => MockClient((_) async => http.Response.bytes(
            utf8.encode(
                jsonEncode({'results': data, 'total_count': data.length})),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'})));
  } finally {
    FlutterError.onError = originalOnError;
    semantics.dispose();
  }
  final problems = [...audit.problems, ...audit.tooSmall];
  expect(problems, isEmpty,
      reason: [...problems, ...details.take(4)].join('\n\n'));
}

Future<void> _tab(
    WidgetTester t, ProviderContainer container, int index) async {
  container.read(navigationProvider.notifier).selectTab(index);
  await settle(t);
}

Future<void> _tapVisible(WidgetTester t, Finder finder) async {
  await t.ensureVisible(finder);
  await t.pump(const Duration(milliseconds: 300));
  await t.tap(finder);
  await settle(t);
}

void main() {
  setUpMainScreenTests();

  setUpAll(() async {
    // La police réelle : la police de test fausserait les largeurs.
    final loader = FontLoader('Inter');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Inter-$weight.ttf'));
    }
    await loader.load();
  });

  for (final scale in [1.0, 2.0]) {
    group('texte à ${(scale * 100).round()} %', () {
      setUp(() => _scale = scale);
      _screens();
    });
  }
}

/// Aucun texte de [finder] n'est coupé par sa limite de lignes.
void _expectWhole(WidgetTester t, Finder finder) {
  final texts = find.descendant(
      of: finder, matching: find.byType(RichText), matchRoot: true);
  expect(texts, findsWidgets);
  for (final paragraph in t.renderObjectList<RenderParagraph>(texts)) {
    expect(paragraph.didExceedMaxLines, isFalse,
        reason: paragraph.text.toPlainText());
  }
}

/// Aucun texte de [finder] n'est rogné ni coupé au milieu d'un mot.
void _expectReadable(WidgetTester t, Finder finder) {
  _expectWhole(t, finder);
  final texts = find.descendant(
      of: finder, matching: find.byType(RichText), matchRoot: true);
  for (final paragraph in t.renderObjectList<RenderParagraph>(texts)) {
    final text = paragraph.text.toPlainText();
    if (!paragraph.softWrap) {
      expect(paragraph.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(paragraph.size.width + 0.5),
          reason: 'rogné : $text');
    }
    // Les mots seuls : les icônes sont aussi des paragraphes.
    for (final word in RegExp(r'[A-Za-zÀ-ÿ]{2,}').allMatches(text)) {
      final lines = paragraph
          .getBoxesForSelection(
              TextSelection(baseOffset: word.start, extentOffset: word.end))
          .map((box) => box.top.round())
          .toSet();
      expect(lines.length, 1, reason: 'mot coupé : ${word[0]}');
    }
  }
}

void _screens() {
  testWidgets('accueil', (t) async {
    await _audit(t, const MainScreen(), (audit, _) async {
      await audit.screen('accueil');
    });
  });

  testWidgets('catégories (onglet)', (t) async {
    await _audit(t, const MainScreen(), (audit, container) async {
      await _tab(t, container, 1);
      expect(find.byType(CategoriesScreen), findsOneWidget);
      if (_scale >= 1.5) {
        _expectReadable(
            t,
            find.text('Accédez à tous les rappels de produits sans filtrage '
                'par catégorie'));
      }
      await audit.screen('catégories');
    });
  });

  testWidgets('liste par catégorie', (t) async {
    await _audit(
        t,
        const RappelListScreen(
            categoryKey: 'alimentation',
            categoryTitle: 'Alimentation'), (audit, _) async {
      await audit.screen('liste');
      expect(
          find.descendant(
              of: find.byType(ListView), matching: find.text('12 résultats')),
          findsOneWidget);
      final title = t.widget<Text>(find.textContaining(_longTitle).first);
      expect(title.maxLines, _scale >= 1.5 ? 4 : 2);
    });
  });

  testWidgets('liste par catégorie : synchro en échec', (t) async {
    await _audit(
        t,
        const RappelListScreen(
            categoryKey: 'alimentation',
            categoryTitle: 'Alimentation'), (audit, _) async {
      expect(find.text('Réessayer'), findsOneWidget);
      await audit.screen('synchro en échec');
      expect(
          t.getTopLeft(find.widgetWithText(TextButton, 'Réessayer')).dy,
          greaterThanOrEqualTo(t
              .getBottomLeft(find.textContaining('Échec de la synchronisation'))
              .dy));
    },
        status: SyncStatus(
            phase: SyncPhase.failed, lastSuccessAt: DateTime.utc(2026, 12, 1)));
  });

  testWidgets('accueil : hors ligne et synchro en échec', (t) async {
    await _audit(t, const MainScreen(), (audit, _) async {
      await audit.screen('accueil hors ligne');
    },
        status: SyncStatus(
            phase: SyncPhase.failed,
            offline: true,
            lastSuccessAt: DateTime.utc(2026, 12, 1)));
  });

  testWidgets('recherche : historique et confirmation', (t) async {
    await _audit(t, const SearchScreen(), (audit, _) async {
      await audit.screen('historique');
      await _tapVisible(t, find.text('Effacer l\'historique'));
      await audit.screen('historique, confirmation');
      await t.pump(const Duration(seconds: 4));
    });
  });

  testWidgets('recherche : résultats avec filtres actifs', (t) async {
    await _audit(t, const SearchScreen(initialQuery: 'fromage'),
        (audit, _) async {
      await audit.screen('résultats');
      for (final text in ['90 jours', 'Récent']) {
        expect(
            find.descendant(
                of: find.byType(ListView), matching: find.text(text)),
            findsOneWidget);
      }
    }, prefs: {
      ..._seed(),
      'active_filters': jsonEncode(
          {'dateDays': 90, 'brandKeyword': 'Fromageries', 'readFilter': 'all'}),
    });
  });

  testWidgets('filtres', (t) async {
    await _audit(t, const SearchScreen(), (audit, _) async {
      await t.tap(find.byTooltip('Filtres'));
      await settle(t);
      await audit.screen('filtres');
      final sheet = t
          .state<ScrollableState>(find
              .descendant(
                  of: find.byType(FilterPanel),
                  matching: find.byType(Scrollable))
              .first)
          .position;
      sheet.jumpTo(sheet.maxScrollExtent);
      await t.pump(const Duration(milliseconds: 300));
      final apply = t.getCenter(find.text('Appliquer les filtres'));
      final reset = t.getCenter(find.text('Réinitialiser'));
      if (_scale >= 1.5) {
        expect(apply.dy, lessThan(reset.dy), reason: 'principal au-dessus');
      } else {
        expect(apply.dy, reset.dy);
        expect(apply.dx, greaterThan(reset.dx));
      }
    });
  });

  testWidgets('fiche', (t) async {
    await _audit(t, RappelDetailsPage(rappel: _rappel(1)), (audit, _) async {
      await audit.screen('fiche');
      // T-10-07 : risques et consignes ne sont jamais tronqués.
      _expectWhole(t, find.byType(SingleChildScrollView));
      _expectWhole(t, find.text('Fiche officielle'));
      expect(find.byType(SelectionArea), findsOneWidget);
    });
  });

  testWidgets('fiche hors ligne', (t) async {
    await _audit(t, RappelDetailsPage(rappel: _rappel(1)), (audit, _) async {
      await audit.screen('fiche hors ligne');
    }, status: const SyncStatus(offline: true, noConnectivity: true));
  });

  testWidgets('favoris', (t) async {
    await _audit(t, const MainScreen(), (audit, container) async {
      await _tab(t, container, 2);
      expect(find.byTooltip('Retirer des favoris'), findsWidgets);
      _expectReadable(t, find.byType(RiskBadge).first);
      if (_scale >= 1.5) _expectReadable(t, find.text(_longBrand).first);
      await audit.screen('favoris');
    });
  });

  testWidgets('Fil', (t) async {
    await _audit(t, const MainScreen(), (audit, container) async {
      await _tab(t, container, kAlertesTabIndex);
      await audit.screen('Fil');
    });
  });

  testWidgets('Abonnements', (t) async {
    await _audit(t, const MainScreen(), (audit, container) async {
      container
          .read(navigationProvider.notifier)
          .openAlertes(AlertesSubTab.abonnements);
      await settle(t);
      expect(find.text('Marques suivies'), findsOneWidget);
      for (final tab in ['Fil', 'Abonnements']) {
        final label =
            find.descendant(of: find.byType(TabBar), matching: find.text(tab));
        _expectReadable(t, label);
        expect(t.getTopLeft(label).dx, greaterThanOrEqualTo(0));
        expect(t.getTopRight(label).dx, lessThanOrEqualTo(360));
      }
      await audit.screen('Abonnements');
    });
  });

  testWidgets('liste d\'un suivi', (t) async {
    await _audit(
        t,
        const FollowRappelsScreen(
            follow: (isBrand: true, value: _longBrand),
            title: _longBrand), (audit, _) async {
      await audit.screen('suivi');
    });
  });

  testWidgets('scanner puis résultat « rappelé »', (t) async {
    await _audit(t, const BarcodeScannerPage(), (audit, _) async {
      await audit.screen('scanner');
      await _tapVisible(t, find.text('Scanner un produit'));
      expect(find.text('Scanner le code-barres'), findsOneWidget);
      await audit.screen('caméra');
      t.state<NavigatorState>(find.byType(Navigator)).pop('3017620422003');
      await settle(t);
      expect(find.text('ATTENTION : produit rappelé !'), findsOneWidget);
      await audit.screen('résultat rappelé');
    }, results: _rappels.take(2).toList());
  });

  testWidgets('À propos', (t) async {
    await _audit(t, const AboutScreen(), (audit, _) async {
      await audit.screen('À propos');
    });
  });

  testWidgets('contact avec erreurs de validation', (t) async {
    await _audit(t, const ContactScreen(), (audit, _) async {
      await audit.screen('contact');
      _expectReadable(t, find.text('Adresse e-mail'));
      await _tapVisible(t, find.text('Envoyer le message'));
      expect(find.text('Veuillez entrer votre nom'), findsOneWidget);
      await audit.screen('contact, erreurs');
      _expectWhole(t, find.text('Veuillez entrer une adresse e-mail valide'));
    });
  });

  testWidgets('onboarding', (t) async {
    await _audit(t, const OnboardingScreen(), (audit, _) async {
      await audit.screen('onboarding 1');
      for (var page = 2; page <= 3; page++) {
        await t.tap(find.text('Suivant'));
        await settle(t);
        await audit.screen('onboarding $page');
      }
    });
  });

  testWidgets('premier lancement hors ligne', (t) async {
    await _audit(t, const MainScreen(), (audit, _) async {
      await audit.screen('premier lancement');
    },
        status: const SyncStatus(
            localEmpty: true, noConnectivity: true, offline: true));
  });
}
