import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/widgets/app_menu.dart';
import 'package:vigiconso/widgets/home/home_header_delegate.dart';

void main() {
  late TextEditingController controller;
  late FocusNode focusNode;
  late List<String> submitted;
  late int scans;

  setUp(() {
    controller = TextEditingController();
    focusNode = FocusNode();
    submitted = [];
    scans = 0;
  });

  tearDown(() {
    controller.dispose();
    focusNode.dispose();
  });

  Future<void> pumpHeader(WidgetTester t,
      {Brightness brightness = Brightness.light,
      double textScale = 1.0}) async {
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode:
          brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: inner!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => CustomScrollView(slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: HomeHeaderDelegate(
                metrics: HomeHeaderMetrics.compute(
                  textScaler: MediaQuery.textScalerOf(context),
                  topPadding: MediaQuery.paddingOf(context).top,
                ),
                searchController: controller,
                searchFocusNode: focusNode,
                onSubmitted: submitted.add,
                onScan: () => scans++,
              ),
            ),
            SliverList.list(
              children:
                  List.generate(40, (i) => ListTile(title: Text('L$i'))),
            ),
          ]),
        ),
      ),
    ));
    await t.pump();
  }

  final field = find.byKey(const Key('home-search-field'));

  test('hauteurs du contrat à 100 % : 64 replié, 140 déplié', () {
    final m = HomeHeaderMetrics.compute(
        textScaler: TextScaler.noScaling, topPadding: 0);
    expect(m.collapsed, 64);
    expect(m.expanded, inInclusiveRange(139, 141));
  });

  test('les hauteurs suivent la taille du texte', () {
    final normal = HomeHeaderMetrics.compute(
        textScaler: TextScaler.noScaling, topPadding: 0);
    final large = HomeHeaderMetrics.compute(
        textScaler: const TextScaler.linear(2.0), topPadding: 0);
    expect(large.collapsed, greaterThan(normal.collapsed));
    expect(large.expanded, greaterThan(normal.expanded));
    expect(large.expanded, greaterThan(large.collapsed));
  });

  testWidgets('la recherche reste visible une fois l\'en-tête replié',
      (t) async {
    await pumpHeader(t);
    await t.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await t.pumpAndSettle();

    expect(field.hitTestable(), findsOneWidget);
    final opacity = t.widget<Opacity>(find
        .ancestor(of: find.text('VigilConso'), matching: find.byType(Opacity))
        .first);
    expect(opacity.opacity, 0);
    // Le menu estompé ne reçoit plus de toucher (T-08-08).
    expect(find.byType(AppMenu).hitTestable(), findsNothing);
  });

  testWidgets('la validation au clavier transmet la saisie', (t) async {
    await pumpHeader(t);
    await t.enterText(field, 'nutella');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.pump();
    expect(submitted, ['nutella']);
  });

  testWidgets('l\'icône de scan appelle onScan une fois', (t) async {
    await pumpHeader(t);
    await t.tap(find.byTooltip('Scanner un code-barres'));
    await t.pump();
    expect(scans, 1);
  });

  testWidgets('le champ garde le focus pendant le défilement', (t) async {
    await pumpHeader(t);
    await t.tap(field);
    await t.pump();
    expect(focusNode.hasFocus, isTrue);

    await t.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await t.pumpAndSettle();
    expect(focusNode.hasFocus, isTrue);

    await t.drag(find.byType(CustomScrollView), const Offset(0, 300));
    await t.pumpAndSettle();
    expect(focusNode.hasFocus, isTrue);
  });

  testWidgets('sans badge de version ni débordement à 320 px et 200 %',
      (t) async {
    t.view.physicalSize = const Size(320, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    for (final brightness in Brightness.values) {
      await pumpHeader(t, brightness: brightness, textScale: 2.0);
      await t.pumpAndSettle();
      expect(find.text('v1.1.0'), findsNothing);
      expect(t.takeException(), isNull);

      await t.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await t.pumpAndSettle();
      expect(field.hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('AppMenu transmet la couleur d\'icône', (t) async {
    Future<Color?> iconColorOf(Widget menu) async {
      await t.pumpWidget(MaterialApp(home: Scaffold(body: menu)));
      return t
          .widget<PopupMenuButton<String>>(
              find.byType(PopupMenuButton<String>))
          .iconColor;
    }

    expect(await iconColorOf(const AppMenu(iconColor: Colors.white)),
        Colors.white);
    expect(await iconColorOf(const AppMenu()), isNull);
  });
}
