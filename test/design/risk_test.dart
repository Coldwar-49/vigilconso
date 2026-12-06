import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/design/risk.dart';

void main() {
  group('RiskLevel.fromText', () {
    test('null, vide et inconnu', () {
      expect(RiskLevel.fromText(null), RiskLevel.inconnu);
      expect(RiskLevel.fromText(''), RiskLevel.inconnu);
      expect(RiskLevel.fromText('Listeria monocytogenes'), RiskLevel.inconnu);
    });
    test('grave', () {
      for (final t in ['Risque GRAVE', 'sérieux', 'serieux', 'élevé']) {
        expect(RiskLevel.fromText(t), RiskLevel.grave, reason: t);
      }
    });
    test('modéré', () {
      expect(RiskLevel.fromText('Modéré'), RiskLevel.modere);
      expect(RiskLevel.fromText('moyen'), RiskLevel.modere);
    });
    test('faible', () {
      for (final t in ['faible', 'bénin', 'benin']) {
        expect(RiskLevel.fromText(t), RiskLevel.faible, reason: t);
      }
    });
    test('priorité grave > faible', () {
      expect(RiskLevel.fromText('grave et faible'), RiskLevel.grave);
    });
    test('libellés et icônes', () {
      expect(RiskLevel.grave.label, 'Risque grave');
      expect(RiskLevel.grave.icon, Icons.dangerous_outlined);
      expect(RiskLevel.modere.label, 'Risque modéré');
      expect(RiskLevel.modere.icon, Icons.report_problem_outlined);
      expect(RiskLevel.faible.label, 'Risque faible');
      expect(RiskLevel.faible.icon, Icons.check_circle_outline);
      expect(RiskLevel.inconnu.label, 'Risque non précisé');
      expect(RiskLevel.inconnu.icon, Icons.help_outline);
    });
  });

  group('RiskColors', () {
    test('valeurs clair', () {
      expect(RiskColors.light.colorFor(RiskLevel.grave), const Color(0xFFB71C1C));
      expect(RiskColors.light.colorFor(RiskLevel.modere), const Color(0xFFB23A00));
      expect(RiskColors.light.colorFor(RiskLevel.faible), const Color(0xFF1B5E20));
    });
    test('valeurs sombre', () {
      expect(RiskColors.dark.colorFor(RiskLevel.grave), const Color(0xFFFF8A80));
      expect(RiskColors.dark.colorFor(RiskLevel.modere), const Color(0xFFFFB74D));
      expect(RiskColors.dark.colorFor(RiskLevel.faible), const Color(0xFF81C784));
    });
    test('couleurs distinctes', () {
      for (final c in [RiskColors.light, RiskColors.dark]) {
        final s = {c.grave, c.modere, c.faible};
        expect(s.length, 3);
      }
    });
    test('lerp et copyWith', () {
      final l = RiskColors.dark.lerp(RiskColors.light, 0);
      expect(l.grave, RiskColors.dark.grave);
      expect(RiskColors.dark.lerp(RiskColors.light, 1).grave, RiskColors.light.grave);
      expect(RiskColors.light.lerp(null, 0.5), RiskColors.light);
      expect(RiskColors.light.copyWith(grave: Colors.pink).grave, Colors.pink);
    });
  });

  group('context.riskColors', () {
    testWidgets('repli clair sans extension', (tester) async {
      late RiskColors got;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(),
        home: Builder(builder: (c) {
          got = c.riskColors;
          return const SizedBox();
        }),
      ));
      expect(got.grave, RiskColors.light.grave);
    });
    testWidgets('repli sombre sans extension', (tester) async {
      late RiskColors got;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: Builder(builder: (c) {
          got = c.riskColors;
          return const SizedBox();
        }),
      ));
      expect(got.grave, RiskColors.dark.grave);
    });
  });
}
