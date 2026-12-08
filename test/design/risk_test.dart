import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/design/risk.dart';

void main() {
  group('RiskColors', () {
    test('couleurs du résultat de scan, clair et sombre', () {
      expect(RiskColors.light.grave, const Color(0xFFB71C1C));
      expect(RiskColors.light.faible, const Color(0xFF1B5E20));
      expect(RiskColors.dark.grave, const Color(0xFFFF8A80));
      expect(RiskColors.dark.faible, const Color(0xFF81C784));
    });
    test('couleurs distinctes', () {
      for (final c in [RiskColors.light, RiskColors.dark]) {
        final s = {c.grave, c.faible};
        expect(s.length, 2);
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
