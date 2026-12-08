// SCRN-04 : scanner, résultat de scan, À propos, Contact et onboarding.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
// ignore: implementation_imports
import 'package:mobile_scanner/src/mobile_scanner_view_attributes.dart';
// ignore: implementation_imports
import 'package:mobile_scanner/src/objects/start_options.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/screens/about_screen.dart';
import 'package:vigiconso/screens/barcode_scanner.dart';
import 'package:vigiconso/screens/contact_screen.dart';
import 'package:vigiconso/screens/onboarding_screen.dart';
import 'package:vigiconso/services/scan_lookup_service.dart';
import 'package:vigiconso/widgets/scan_result_view.dart';

const _recalls = [
  {
    'libelle': 'Pizza quatre fromages',
    'marque_produit': 'Nestle',
    'motif_rappel': 'Présence de Listeria',
    'date_publication': '2026-12-01',
    'lien_vers_la_fiche_rappel': 'https://rappel.conso.gouv.fr/fiche/1',
  },
  {'modeles_ou_references': 'Référence B'},
];

/// Caméra factice : le démarrage réussit, l'aperçu reste vide.
class _FakeCamera extends MobileScannerPlatform {
  @override
  Stream<BarcodeCapture?> get barcodesStream => const Stream.empty();

  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();

  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();

  @override
  Future<MobileScannerViewAttributes> start(StartOptions startOptions) async =>
      const MobileScannerViewAttributes(
          currentTorchMode: TorchState.unavailable, size: Size(640, 480));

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

void _narrow(WidgetTester t) {
  t.view.physicalSize = const Size(320, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Widget _app(Widget home, {ThemeData? theme, double textScale = 1}) =>
    MaterialApp(
      theme: theme ?? AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    );

Future<void> _pumpResult(
  WidgetTester t,
  ScanLookupResult result, {
  ThemeData? theme,
  double textScale = 1,
}) =>
    t.pumpWidget(_app(
      Scaffold(
        body: SingleChildScrollView(child: ScanResultView(result: result)),
      ),
      theme: theme,
      textScale: textScale,
    ));

TextStyle? _styleOf(WidgetTester t, String text) =>
    t.widget<Text>(find.text(text)).style;

void main() {
  group('Résultat de scan', () {
    const recalled = ScanLookupResult(ScanOutcome.recalled,
        recalls: _recalls, gtin: '123', totalCount: 2, fromLocal: true);

    testWidgets('rappel trouvé : une carte par rappel, texte lisible',
        (t) async {
      await _pumpResult(t, recalled);

      expect(find.text('ATTENTION: Produit rappelé!'), findsOneWidget);
      expect(find.textContaining('⚠'), findsNothing);
      expect(find.text('Code-barres : 123'), findsOneWidget);
      expect(find.text('(données hors ligne)'), findsOneWidget);
      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.textContaining('--- Rappel'), findsNothing);
      expect(find.textContaining('autres rappels'), findsNothing);

      final tt = AppTheme.light.textTheme;
      expect(_styleOf(t, 'Pizza quatre fromages')?.fontSize,
          tt.titleSmall?.fontSize);
      expect(_styleOf(t, 'Référence B')?.fontWeight,
          tt.titleSmall?.fontWeight);
      expect(find.text('Marque : Nestle'), findsOneWidget);
      expect(find.text('Raison : Présence de Listeria'), findsOneWidget);
      expect(find.text('Date : 2026-12-01'), findsOneWidget);
      expect(find.text('Marque : Non spécifiée'), findsOneWidget);
      expect(find.text('Raison : Non spécifiée'), findsOneWidget);
      expect(find.text('Date : Non spécifiée'), findsOneWidget);
      expect(
          find.widgetWithText(
              SelectableText, 'https://rappel.conso.gouv.fr/fiche/1'),
          findsOneWidget);
      expect(find.byType(SelectableText), findsOneWidget);

      final red = RiskColors.light.grave;
      final inCards = t.widgetList<Text>(find.descendant(
          of: find.byType(AppCard), matching: find.byType(Text)));
      expect(inCards, isNotEmpty);
      for (final text in inCards) {
        expect(text.style?.color, isNot(red), reason: text.data);
      }
      expect(_styleOf(t, 'ATTENTION: Produit rappelé!')?.color, red);
    });

    testWidgets('au-delà de 5 rappels : nombre restant', (t) async {
      // En ligne, l'API ne renvoie que 5 rappels (limit=5).
      await _pumpResult(
          t,
          ScanLookupResult(ScanOutcome.recalled,
              recalls: List.filled(5, _recalls.first),
              gtin: '123',
              totalCount: 8));

      expect(find.textContaining('3 autres rappels'), findsOneWidget);
      expect(find.text('(données hors ligne)'), findsNothing);
    });

    // WR-07 : les résultats locaux sont tous affichés.
    testWidgets('plus de 5 rappels locaux : aucun « autre » annoncé',
        (t) async {
      await _pumpResult(
          t,
          ScanLookupResult(ScanOutcome.recalled,
              recalls: List.filled(7, _recalls.first),
              gtin: '123',
              totalCount: 7,
              fromLocal: true));

      expect(find.byType(AppCard), findsNWidgets(7));
      expect(find.textContaining('autres rappels'), findsNothing);
    });

    testWidgets('aucun rappel : phrase inchangée', (t) async {
      await _pumpResult(
          t, const ScanLookupResult(ScanOutcome.clear, gtin: '123'));

      expect(
          find.text(
              '✅ Aucun rappel trouvé pour ce produit (code-barres: 123)'),
          findsOneWidget);
    });

    testWidgets('incomplet : titre en titleMedium', (t) async {
      await _pumpResult(t, const ScanLookupResult(ScanOutcome.incomplete));

      final style = _styleOf(t, 'Vérification incomplète hors ligne');
      final expected = AppTheme.light.textTheme.titleMedium;
      expect(style?.fontSize, expected?.fontSize);
      expect(style?.fontWeight, expected?.fontWeight);
    });

    for (final outcome in ScanOutcome.values) {
      testWidgets('${outcome.name} : 320 px à 200 %, clair et sombre',
          (t) async {
        _narrow(t);
        for (final theme in [AppTheme.light, AppTheme.dark]) {
          await _pumpResult(
            t,
            ScanLookupResult(outcome,
                recalls:
                    outcome == ScanOutcome.recalled ? _recalls : const [],
                gtin: '3017620422003',
                totalCount: 8,
                fromLocal: true),
            theme: theme,
            textScale: 2,
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }
      });
    }
  });

  group('Scanner', () {
    const permissions =
        MethodChannel('flutter.baseflow.com/permissions/methods');

    Future<void> pumpScanner(WidgetTester t, {double textScale = 1}) async {
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(permissions, (call) async => 1);
      addTearDown(
          () => messenger.setMockMethodCallHandler(permissions, null));
      final camera = MobileScannerPlatform.instance;
      MobileScannerPlatform.instance = _FakeCamera();
      addTearDown(() => MobileScannerPlatform.instance = camera);
      await t.pumpWidget(ProviderScope(
        child: _app(const BarcodeScannerPage(), textScale: textScale),
      ));
      await t.pump();
    }

    testWidgets('message d\'attente dans une carte pleine largeur',
        (t) async {
      _narrow(t);
      await pumpScanner(t);

      final card = find.ancestor(
          of: find.text('Scannez un code-barres pour vérifier les rappels'),
          matching: find.byType(AppCard));
      expect(card, findsOneWidget);
      expect(t.getSize(card).width, 320 - 2 * AppSpacing.xl);
    });

    testWidgets('écran caméra : légende en bas, sans débordement',
        (t) async {
      _narrow(t);
      await pumpScanner(t, textScale: 2);

      await t.ensureVisible(find.text('Scanner un produit'));
      await t.tap(find.text('Scanner un produit'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));

      final legend = find.text('Placez le code-barres devant la caméra');
      expect(legend, findsOneWidget);
      expect(t.getSize(find.byType(MobileScanner)).width, 320);
      expect(t.getRect(legend).bottom, 640 - AppSpacing.lg);
      expect(t.takeException(), isNull);
    });

    // WR-05 : une page sous le scanner permet de voir une fermeture de trop.
    Future<void Function(BarcodeCapture)> openCamera(WidgetTester t) async {
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(permissions, (call) async => 1);
      addTearDown(
          () => messenger.setMockMethodCallHandler(permissions, null));
      final camera = MobileScannerPlatform.instance;
      MobileScannerPlatform.instance = _FakeCamera();
      addTearDown(() => MobileScannerPlatform.instance = camera);
      await t.pumpWidget(ProviderScope(
        overrides: [
          scanLookupServiceProvider.overrideWithValue(ScanLookupService(null)),
        ],
        child: _app(Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => const BarcodeScannerPage())),
            child: const Text('ouvrir'),
          ),
        )),
      ));
      await t.tap(find.text('ouvrir'));
      await t.pumpAndSettle();
      await t.tap(find.text('Scanner un produit'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      return t.widget<MobileScanner>(find.byType(MobileScanner)).onDetect!;
    }

    // Code non EAN : le résultat « invalide » ne demande aucune requête.
    const capture = BarcodeCapture(barcodes: [Barcode(rawValue: 'abc')]);

    testWidgets('deux détections : un seul écran fermé', (t) async {
      final onDetect = await openCamera(t);
      onDetect(capture);
      onDetect(capture);
      await t.pumpAndSettle();

      expect(find.byType(BarcodeScannerPage), findsOneWidget);
      expect(find.byType(ScanResultView), findsOneWidget);
    });

    testWidgets('détection pendant le retour : la vérification reste ouverte',
        (t) async {
      final onDetect = await openCamera(t);
      await t.tap(find.byIcon(Icons.arrow_back).last);
      await t.pump();
      onDetect(capture);
      await t.pumpAndSettle();

      expect(find.byType(BarcodeScannerPage), findsOneWidget);
      expect(find.text('Scan annulé'), findsOneWidget);
    });
  });

  group('À propos', () {
    testWidgets('logo, nom, version et trois cartes', (t) async {
      t.view.physicalSize = const Size(800, 2000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(const AboutScreen()));

      final tt = AppTheme.light.textTheme;
      expect(_styleOf(t, 'VigilConso')?.fontSize, tt.titleLarge?.fontSize);
      expect(find.text('Version 2.1.0'), findsOneWidget);
      expect(find.byType(AppCard), findsNWidgets(3));
      for (final title in [
        'À propos de l\'application',
        'Contact',
        'Mentions légales',
      ]) {
        final header = find.widgetWithText(SectionHeader, title);
        expect(header, findsOneWidget);
        expect(t.widget<SectionHeader>(header).compact, isTrue);
        expect(find.ancestor(of: header, matching: find.byType(AppCard)),
            findsOneWidget);
      }
      expect(find.textContaining('rappels de produits en France'), findsOneWidget);
      expect(find.textContaining('vigilconso@gmail.com'), findsOneWidget);
      expect(find.textContaining('Tous droits réservés'), findsOneWidget);
      // Largeur maximale 600, marges de 24 : les cartes l'occupent en entier.
      for (var i = 0; i < 3; i++) {
        expect(t.getSize(find.byType(AppCard).at(i)).width,
            600 - 2 * AppSpacing.xl);
      }
    });
  });

  group('Contact', () {
    testWidgets('titre, champs, validation et écart unique', (t) async {
      t.view.physicalSize = const Size(800, 2000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(const ContactScreen()));

      expect(_styleOf(t, 'Contactez-nous')?.fontSize,
          AppTheme.light.textTheme.titleLarge?.fontSize);
      expect(find.widgetWithText(SectionHeader, 'Formulaire de contact'),
          findsOneWidget);
      for (final label in [
        'Nom complet',
        'Adresse email',
        'Sujet',
        'Message',
      ]) {
        expect(find.widgetWithText(TextFormField, label), findsOneWidget);
      }

      final lastField =
          t.getRect(find.widgetWithText(TextFormField, 'Message'));
      final button = t.getRect(find.byType(FilledButton));
      expect(button.top - lastField.bottom, AppSpacing.xl);

      await t.tap(find.text('Envoyer le message'));
      await t.pump();
      expect(find.text('Veuillez entrer votre nom'), findsOneWidget);
    });

    testWidgets('message d\'état au-dessus du bouton', (t) async {
      t.view.physicalSize = const Size(800, 2000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(const ContactScreen()));
      Future<void> fill(String label, String value) =>
          t.enterText(find.widgetWithText(TextFormField, label), value);
      await fill('Nom complet', 'Jeanne');
      await fill('Adresse email', 'jeanne@example.com');
      await fill('Sujet', 'Question');
      await fill('Message', 'Un message assez long.');

      // En test, toute requête HTTP répond 400 sans corps : erreur réseau.
      await t.tap(find.text('Envoyer le message'));
      await t.pumpAndSettle();

      final status = find.text('Erreur réseau. Réessayez.');
      expect(status, findsOneWidget);
      expect(t.getRect(status).bottom,
          lessThan(t.getRect(find.byType(FilledButton)).top));
    });
  });

  group('Onboarding', () {
    testWidgets('« Passer », « Suivant » puis « Commencer »', (t) async {
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(_app(const OnboardingScreen()));

      final skip = find.widgetWithText(AppButton, 'Passer');
      expect(skip, findsOneWidget);
      expect(t.widget<AppButton>(skip).variant, AppButtonVariant.tertiary);
      expect(find.widgetWithText(TextButton, 'Passer'), findsOneWidget);
      expect(_styleOf(t, 'Bienvenue sur VigilConso')?.fontSize,
          AppTheme.light.textTheme.titleLarge?.fontSize);

      await t.tap(find.text('Suivant'));
      await t.pumpAndSettle();
      expect(find.text('Scannez vos produits'), findsOneWidget);

      await t.tap(find.text('Suivant'));
      await t.pumpAndSettle();
      expect(find.text('Alertes instantanées'), findsOneWidget);
      expect(find.text('Commencer'), findsOneWidget);
    });

    testWidgets('320 px à 200 %, clair et sombre : chaque page défile',
        (t) async {
      _narrow(t);
      SharedPreferences.setMockInitialValues({});
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        await t.pumpWidget(KeyedSubtree(
          key: ValueKey(theme.brightness),
          child: _app(const OnboardingScreen(), theme: theme, textScale: 2),
        ));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        for (var page = 1; page < 3; page++) {
          await t.tap(find.text('Suivant'));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }
        expect(find.text('Commencer'), findsOneWidget);
      }
    });
  });

  group('320 px à 200 %', () {
    for (final entry in <String, Widget>{
      'À propos': const AboutScreen(),
      'Contact': const ContactScreen(),
    }.entries) {
      testWidgets('${entry.key}, clair et sombre : aucune exception',
          (t) async {
        _narrow(t);
        for (final theme in [AppTheme.light, AppTheme.dark]) {
          await t.pumpWidget(
              _app(entry.value, theme: theme, textScale: 2));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }
      });
    }
  });

  group('porte de phase', () {
    /// Lignes de code seules : les commentaires ne comptent pas.
    String code(String path) => File(path)
        .readAsLinesSync()
        .where((line) => !line.trimLeft().startsWith('//'))
        .join('\n');

    test('aucun titre en headlineSmall dans les écrans', () {
      final screens = Directory('lib/screens')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      expect(screens, isNotEmpty);
      for (final f in screens) {
        expect(code(f.path), isNot(contains('headlineSmall')), reason: f.path);
      }
    });

    test('aucune graisse locale dans les écrans refondus', () {
      for (final path in [
        'lib/screens/rappel_screen.dart',
        'lib/screens/search_screen.dart',
        'lib/screens/rappel_details_page.dart',
        'lib/screens/favorites_screen.dart',
        'lib/screens/categories_screen.dart',
        'lib/widgets/filter_panel.dart',
        'lib/widgets/rappel_card.dart',
        'lib/widgets/scan_result_view.dart',
      ]) {
        expect(code(path), isNot(contains('fontWeight')), reason: path);
      }
    });

    test('pas de rouge d\'erreur sur la fiche détail (D-04)', () {
      final details = code('lib/screens/rappel_details_page.dart');
      expect(details, isNot(contains('cs.error')));
      expect(details, isNot(contains('colorScheme.error')));
    });
  });
}
