import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/design/design.dart';

import '../helpers/pump_themed.dart';

void main() {
  // Sans police chargée, le moteur de test prend 1 em par caractère.
  setUpAll(() async {
    final loader = FontLoader('Inter');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Inter-$w.ttf'));
    }
    await loader.load();
  });

  const action = 'Toutes les catégories';
  final header = SectionHeader(
    title: 'Catégories',
    trailing: TextButton(onPressed: () {}, child: const Text(action)),
  );

  double dy(WidgetTester t, String text) => t.getCenter(find.text(text)).dy;

  testWidgets('360 px à 100 % : action sur la ligne du titre', (t) async {
    await pumpThemed(t, header);
    expect(dy(t, action), closeTo(dy(t, 'Catégories'), 4));
    expect(t.takeException(), isNull);
  });

  testWidgets('288 px : action sous le titre', (t) async {
    await pumpThemed(t, header, width: 288);
    expect(dy(t, action), greaterThan(dy(t, 'Catégories')));
    expect(t.takeException(), isNull);
  });

  testWidgets('texte à 200 % : repli en clair et en sombre', (t) async {
    for (final brightness in Brightness.values) {
      await pumpThemed(t, header, brightness: brightness, textScale: 2.0);
      await t.pumpAndSettle();
      expect(dy(t, action), greaterThan(dy(t, 'Catégories')));
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('sans action : une seule ligne, sans LayoutBuilder', (t) async {
    await pumpThemed(t, const SectionHeader(title: 'Catégories'));
    final inHeader = find.byType(SectionHeader);
    expect(find.descendant(of: inHeader, matching: find.byType(Row)),
        findsOneWidget);
    expect(
        find.descendant(of: inHeader, matching: find.byType(LayoutBuilder)),
        findsNothing);
  });

  testWidgets('360 px à 100 % : action alignée à droite', (t) async {
    await pumpThemed(t, header);
    expect(t.getRect(find.byType(TextButton)).right,
        closeTo(t.getRect(find.byType(SectionHeader)).right, 1));
  });

  testWidgets('328 px à 115 % et 130 % : titre sur une seule ligne', (t) async {
    for (final scale in [1.15, 1.3]) {
      await pumpThemed(t, header, width: 328, textScale: scale);
      await t.pumpAndSettle();
      final title = find.text('Catégories');
      final style = Theme.of(t.element(title)).textTheme.titleLarge!;
      expect(t.getSize(title).height,
          lessThan(1.5 * style.fontSize! * scale * (style.height ?? 1.2)),
          reason: 'échelle $scale');
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('titre de 80 caractères : action sous le titre', (t) async {
    final long = 'Catégorie ' * 8;
    await pumpThemed(
        t,
        SectionHeader(
            title: long,
            trailing:
                TextButton(onPressed: () {}, child: const Text(action))));
    expect(dy(t, action), greaterThan(dy(t, long)));
    expect(t.takeException(), isNull);
  });
}
