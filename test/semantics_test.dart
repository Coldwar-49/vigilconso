// Lecteur d'écran, cibles tactiles et annonces (10-03, POLISH-03).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/screens/barcode_scanner.dart';
import 'package:vigiconso/screens/contact_screen.dart';
import 'package:vigiconso/screens/onboarding_screen.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/screens/search_screen.dart';
import 'package:vigiconso/services/alerts_notifier.dart';
import 'package:vigiconso/services/image_store.dart';
import 'package:vigiconso/services/scan_lookup_service.dart';
import 'package:vigiconso/widgets/filter_panel.dart';
import 'package:vigiconso/widgets/home/latest_alert_card.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/scan_result_view.dart';
import 'package:vigiconso/widgets/state_message.dart';
import 'package:vigiconso/widgets/sync_status_bar.dart';

import 'helpers/main_screen_harness.dart';
import 'helpers/offline_overrides.dart';
import 'helpers/pump_themed.dart';

final _now = DateTime(2026, 12, 7);

const Map<String, dynamic> _yaourt = {
  'libelle': 'Yaourt nature',
  'marque_produit': 'Danone',
  'categorie_produit': 'alimentation',
  'risques_encourus': 'Listeria',
  'date_publication': '2026-12-05',
};

const _withImage = {
  ..._yaourt,
  'liens_vers_les_images': 'https://example.test/photo.jpg',
};

/// Chaque image a un fichier « local » : l'image réelle est construite.
class _LocalImageStore extends ImageStore {
  @override
  Future<String?> localPath(String url) async => 'absent.jpg';
}

/// Ni fichier local ni téléchargement : le repli est affiché.
class _MissingImageStore extends ImageStore {
  @override
  Future<String?> localPath(String url) async => null;

  @override
  Future<String?> download(String url) async => null;
}

Future<void> _pump(WidgetTester t, Widget child, {ImageStore? images}) async {
  await pumpThemed(
    t,
    ProviderScope(
      overrides: offlineTestOverrides(imageStore: images),
      child: SingleChildScrollView(child: child),
    ),
  );
}

RappelCard _card(Map<String, dynamic> rappel,
        {bool isRead = false, Widget? trailing, VoidCallback? onTap}) =>
    RappelCard(
      rappel: rappel,
      isRead: isRead,
      trailing: trailing,
      onTap: onTap ?? () {},
      now: _now,
    );

/// Écran complet, assez haut pour que tout soit construit.
Future<void> _open(WidgetTester t, Widget screen, {ImageStore? images}) async {
  t.view.physicalSize = const Size(800, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: offlineTestOverrides(imageStore: images),
    child: MaterialApp(theme: AppTheme.light, home: screen),
  ));
  await t.pump();
}

Matcher get _header => isSemantics(isHeader: true);
Matcher get _live => isSemantics(isLiveRegion: true);

void main() {
  setUpMainScreenTests();

  group('images, boutons, annonces et en-têtes', () {
    testWidgets('images de la fiche puis plein écran', (t) async {
      final handle = t.ensureSemantics();
      await _open(
        t,
        const RappelDetailsPage(rappel: {
          ..._yaourt,
          'liens_vers_les_images':
              'https://example.test/a.jpg|https://example.test/b.jpg',
        }),
        images: _LocalImageStore(),
      );

      final first =
          find.bySemanticsLabel('Photo du produit 1 sur 2, agrandir');
      expect(first, findsOneWidget);
      expect(t.getSemantics(first),
          isSemantics(isButton: true, hasTapAction: true));

      t.semantics.tap(find.semantics
          .byLabel('Photo du produit 1 sur 2, agrandir'));
      await t.pump();
      await t.pump();
      expect(find.byTooltip('Fermer'), findsOneWidget);
      expect(find.bySemanticsLabel('Photo du produit'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('retour de la caméra : « Retour »', (t) async {
      await _open(t, const BarcodeScannerPage());
      await t.tap(find.text('Scanner un produit'));
      await settle(t);

      expect(find.text('Scanner le code-barres'), findsOneWidget);
      expect(find.byTooltip('Retour'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    for (final (count, label) in [
      (1, '1 nouvelle alerte'),
      (3, '3 nouvelles alertes'),
    ]) {
      testWidgets('badge d\'accueil : « $label »', (t) async {
        final handle = t.ensureSemantics();
        await withMainScreen(t, () async {
          await tapDestination(t, 'Favoris');
          newAlertsNotifier.value = count;
          await t.pump();

          expect(find.bySemanticsLabel(RegExp(label)), findsOneWidget);
          expect(find.text('$count'), findsOneWidget);
        });
        handle.dispose();
      });
    }

    for (final (prefs, tooltip) in [
      (<String, Object>{}, 'Filtres'),
      (
        <String, Object>{
          'active_filters': jsonEncode({'brandKeyword': 'Danone'})
        },
        'Filtres (actifs)'
      ),
    ]) {
      testWidgets('bouton des filtres : « $tooltip »', (t) async {
        SharedPreferences.setMockInitialValues(prefs);
        await http.runWithClient(() async {
          await _open(t, const SearchScreen());
          await settle(t);
          expect(find.byTooltip(tooltip), findsOneWidget);
          await t.pumpWidget(const SizedBox());
        }, () => MockClient((_) async => http.Response('{"results":[]}', 200)));
      });
    }

    testWidgets('onboarding : position annoncée et titre en en-tête',
        (t) async {
      final handle = t.ensureSemantics();
      await _open(t, const OnboardingScreen());

      expect(find.bySemanticsLabel('Page 1 sur 3'), findsOneWidget);
      expect(
          t.getSemantics(find.text('Bienvenue sur VigilConso')), _header);
      await t.tap(find.text('Suivant'));
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel('Page 2 sur 3'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('titre « Filtres » en en-tête', (t) async {
      final handle = t.ensureSemantics();
      await _open(
        t,
        Scaffold(
          body: FilterPanel(
              initialState: FilterState.empty,
              onApply: (_) {},
              onReset: () {}),
        ),
      );

      expect(t.getSemantics(find.text('Filtres')), _header);
      handle.dispose();
    });

    testWidgets('contact : en-tête et message d\'envoi annoncé', (t) async {
      final handle = t.ensureSemantics();
      await http.runWithClient(() async {
        await _open(t, const ContactScreen());
        final title = t.getSemantics(find.text('Contactez-nous'));
        expect(title, _header);
        expect(title.label, 'Contactez-nous');

        final fields = find.byType(TextFormField);
        await t.enterText(fields.at(0), 'Jeanne Martin');
        await t.enterText(fields.at(1), 'jeanne@example.com');
        await t.enterText(fields.at(2), 'Question');
        await t.enterText(fields.at(3), 'Un message assez long.');
        await t.tap(find.text('Envoyer le message'));
        await t.pumpAndSettle();

        expect(t.getSemantics(find.text('Message reçu')), _live);
      },
          () => MockClient((_) async => http.Response.bytes(
              utf8.encode('{"message": "Message reçu"}'), 200,
              headers: {'content-type': 'application/json; charset=utf-8'})));
      handle.dispose();
    });

    testWidgets('état d\'erreur annoncé, état neutre non', (t) async {
      final handle = t.ensureSemantics();
      for (final isError in [true, false]) {
        await pumpThemed(
          t,
          StateMessage(
            icon: Icons.info_outline,
            isError: isError,
            title: 'Titre',
            message: 'Détail',
          ),
        );
        final node = t.getSemantics(find.text('Titre'));
        expect(node, isSemantics(isLiveRegion: isError));
        if (isError) expect(node.label, 'Titre\nDétail');
      }
      handle.dispose();
    });

    testWidgets('résultat de scan annoncé', (t) async {
      final handle = t.ensureSemantics();
      await pumpThemed(
        t,
        const ScanResultView(
            result: ScanLookupResult(ScanOutcome.clear, gtin: '200837000000')),
      );

      expect(t.getSemantics(find.textContaining('Aucun rappel')), _live);
      handle.dispose();
    });
  });

  group('contraste et cibles tactiles', () {
    testWidgets("points inactifs de l'onboarding en outline", (t) async {
      await _open(t, const OnboardingScreen());

      final dots = t
          .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
          .map((dot) => (dot.decoration! as BoxDecoration).color)
          .toList();
      final cs = AppTheme.light.colorScheme;
      expect(dots, [cs.primary, cs.outline, cs.outline]);
    });

    testWidgets('« Réessayer » de la synchronisation : 48 dp au moins',
        (t) async {
      var retries = 0;
      await pumpThemed(
        t,
        SyncStatusBar(
          status: const SyncStatus(phase: SyncPhase.failed),
          onRetry: () => retries++,
        ),
      );

      final button = find.byType(TextButton);
      expect(t.getSize(button).height, greaterThanOrEqualTo(48));
      // Le bord haut de la cible répond aussi.
      await t.tapAt(t.getRect(button).topCenter + const Offset(0, 2));
      expect(retries, 1);
    });
  });

  group('cartes', () {
    testWidgets('libellé unique, dans l\'ordre, avec le danger', (t) async {
      final handle = t.ensureSemantics();
      await _pump(t, _card(_yaourt));

      final title = find.bySemanticsLabel(RegExp('Yaourt nature'));
      expect(title, findsOneWidget);
      final label = t.getSemantics(title).label;
      expect(
          label,
          startsWith('Yaourt nature, Danone, 05/12/2026, Alimentation, '
              'danger : Listeria, nouveau, non lu'));
      for (final part in ['Yaourt nature', 'Danone', 'Listeria']) {
        expect(part.allMatches(label).length, 1, reason: label);
      }
      // Les textes visibles ne sont pas relus à part.
      expect(find.bySemanticsLabel('Danger : Listeria'), findsNothing);
      expect(find.bySemanticsLabel('Non lu'), findsNothing);
      expect(t.getSemantics(title),
          isSemantics(isButton: true, hasTapAction: true));
      handle.dispose();
    });

    testWidgets('parties vides omises', (t) async {
      final handle = t.ensureSemantics();
      await _pump(t, _card({'libelle': 'Jouet'}, isRead: true));

      final label =
          t.getSemantics(find.bySemanticsLabel(RegExp('Jouet'))).label;
      expect(label, 'Jouet\nImage indisponible');
      handle.dispose();
    });

    testWidgets('le cœur des favoris reste un nœud distinct', (t) async {
      final handle = t.ensureSemantics();
      var removed = 0;
      var opened = 0;
      await _pump(
        t,
        _card(
          _yaourt,
          onTap: () => opened++,
          trailing: IconButton(
            icon: const Icon(Icons.favorite),
            tooltip: 'Retirer des favoris',
            onPressed: () => removed++,
          ),
        ),
      );

      final card =
          t.getSemantics(find.bySemanticsLabel(RegExp('Yaourt nature')));
      final heart = t.getSemantics(find.byType(IconButton));
      expect(heart.id, isNot(card.id));
      expect(heart,
          isSemantics(tooltip: 'Retirer des favoris', hasTapAction: true));
      expect(card.tooltip, isEmpty);

      t.semantics.tap(find.semantics.byPredicate((n) => n.id == heart.id));
      await t.pump();
      expect((removed, opened), (1, 0));
      handle.dispose();
    });

    testWidgets('vignette réelle : « Photo du produit »', (t) async {
      final handle = t.ensureSemantics();
      await _pump(t, _card(_withImage), images: _LocalImageStore());

      final label = t
          .getSemantics(find.bySemanticsLabel(RegExp('Yaourt nature')))
          .label;
      expect('Photo du produit'.allMatches(label).length, 1, reason: label);
      expect(label, isNot(contains('Image indisponible')));
      handle.dispose();
    });

    testWidgets('repli : « Image indisponible » seul', (t) async {
      final handle = t.ensureSemantics();
      await _pump(t, _card(_withImage), images: _MissingImageStore());
      await t.pump();

      final label = t
          .getSemantics(find.bySemanticsLabel(RegExp('Yaourt nature')))
          .label;
      expect(label, contains('Image indisponible'));
      expect(label, isNot(contains('Photo du produit')));
      handle.dispose();
    });

    testWidgets('dernière alerte : titre, marque, date, nouveau', (t) async {
      final handle = t.ensureSemantics();
      await _pump(
          t, LatestAlertCard(rappel: _yaourt, onTap: () {}, now: _now));

      final title = find.bySemanticsLabel(RegExp('Yaourt nature'));
      expect(title, findsOneWidget);
      expect(t.getSemantics(title).label,
          'Yaourt nature, Danone, 05/12/2026, nouveau\nImage indisponible');
      expect(t.getSemantics(title),
          isSemantics(isButton: true, hasTapAction: true));
      handle.dispose();
    });

    testWidgets('badges lus « Non lu » et « Nouveau », capitales à l\'écran',
        (t) async {
      final handle = t.ensureSemantics();
      await _pump(
        t,
        const Column(children: [
          AppBadge(label: 'NON LU', semanticsLabel: 'Non lu'),
          AppBadge(label: 'NOUVEAU', semanticsLabel: 'Nouveau'),
        ]),
      );

      expect(find.text('NON LU'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Non lu')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('NON LU')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('NOUVEAU')), findsNothing);
      handle.dispose();
    });
  });
}
