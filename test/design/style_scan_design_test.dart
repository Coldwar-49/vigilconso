import 'package:flutter_test/flutter_test.dart';

import '../helpers/style_scan.dart';

int _n(String src, {Map<String, RegExp>? rules}) =>
    scanSource('a.dart', src, rules: rules).length;

void main() {
  test('fontSize littéral', () {
    final v = scanSource('a.dart', "Text('x', style: TextStyle(fontSize: 12))");
    expect(v, hasLength(1));
    expect(v.first.rule, 'fontSize littéral');
  });

  test('EdgeInsets simples', () {
    expect(_n('const EdgeInsets.all(AppSpacing.md)'), 0);
    expect(_n('EdgeInsets.symmetric(horizontal: 7, vertical: 2)'), 1);
    expect(_n('EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 0)'), 0);
  });

  test('SizedBox et rayons', () {
    expect(_n('SizedBox(height: 8)'), 1);
    expect(_n('SizedBox(width: 90, height: 90, child: x)'), 0);
    expect(_n('BorderRadius.circular(12)'), 1);
    expect(_n('BorderRadius.circular(AppRadius.md)'), 0);
  });

  test('couleurs', () {
    expect(_n('Colors.red'), 1);
    expect(_n('Colors.grey.shade200'), 1);
    expect(_n('Colors.white70'), 0);
    expect(_n('Colors.black.withValues(alpha: 0.5)'), 0);
    expect(_n('Colors.transparent'), 0);
    expect(_n('const Color(0xFFB71C1C)'), 1);
  });

  test('componentRules', () {
    expect(_n('Card(child: x)', rules: componentRules), 1);
    expect(_n('AppCard(child: x)', rules: componentRules), 0);
    expect(_n('ElevatedButton(', rules: componentRules), 1);
    expect(_n('FilledButton.icon(', rules: componentRules), 1);
    expect(_n('AppButton(', rules: componentRules), 0);
    expect(_n('FilterChip(', rules: componentRules), 1);
    expect(_n('AppChip(', rules: componentRules), 0);
    expect(_n('_buildSortChip(', rules: componentRules), 0);
  });

  test('commentaires ignorés et numéro de ligne', () {
    expect(_n('// fontSize: 12 Card(', rules: allRules), 0);
    final v = scanSource('a.dart', 'a\nb\nfontSize: 12');
    expect(v.single.line, 3);
  });

  test('les composants partagés sont propres', () {
    expect(scanFiles(dartFilesIn('lib/design/widgets'), rules: styleRules),
        isEmpty);
  });

  group('EdgeInsets imbriqués', () {
    test('positifs', () {
      expect(
          _n('EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 8)'),
          1);
      expect(_n('EdgeInsets.symmetric(horizontal: max(AppSpacing.sm, 4))'), 1);
      final v = scanSource(
          'a.dart', 'x\nEdgeInsets.fromLTRB(\n  AppSpacing.lg,\n  0,\n  16,\n  0)');
      expect(v, hasLength(1));
      expect(v.single.line, 2);
    });

    test('négatifs', () {
      expect(
          _n('EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + AppSpacing.sm)'),
          0);
      expect(_n('EdgeInsets.only(top: MediaQuery.of(context).padding.top)'), 0);
      expect(_n('EdgeInsets.zero'), 0);
    });
  });

  group('spacing littéral', () {
    test('positifs', () {
      expect(_n('Wrap(spacing: 8, runSpacing: 4, children: [])'), 2);
      expect(_n('Row(spacing: 12, children: [])'), 1);
      expect(_n('Column(\n  spacing: 6.5,\n)'), 1);
    });

    test('négatifs', () {
      expect(_n('Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.xs)'), 0);
      expect(_n('Wrap(spacing: 0)'), 0);
      expect(_n('TextStyle(letterSpacing: 0.5)'), 0);
      expect(_n('TextStyle(letterSpacing: 1.2)'), 0);
      expect(_n('wordSpacing: 2'), 0);
    });
  });
}
