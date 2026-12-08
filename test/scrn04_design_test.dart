// SCRN-04 : scanner, résultat de scan, À propos, Contact et onboarding.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
// ignore: implementation_imports
import 'package:mobile_scanner/src/mobile_scanner_platform_interface.dart';
// ignore: implementation_imports
import 'package:mobile_scanner/src/mobile_scanner_view_attributes.dart';
// ignore: implementation_imports
import 'package:mobile_scanner/src/objects/start_options.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/screens/barcode_scanner.dart';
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
        recalls: _recalls, gtin: '123', totalCount: 5, fromLocal: true);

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
      await _pumpResult(
          t,
          const ScanLookupResult(ScanOutcome.recalled,
              recalls: _recalls, gtin: '123', totalCount: 8));

      expect(find.textContaining('3 autres rappels'), findsOneWidget);
      expect(find.text('(données hors ligne)'), findsNothing);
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
  });
}
