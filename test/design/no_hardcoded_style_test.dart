import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/style_scan.dart';

void main() {
  test(
    'aucun style ni composant codé en dur dans lib/screens et lib/widgets '
    '(D-06, DSGN-04)',
    () {
      final v = scanFiles([
        ...dartFilesIn('lib/screens'),
        ...dartFilesIn('lib/widgets'),
      ], rules: allRules);
      expect(v, isEmpty, reason: v.join('\n'));
    },
  );

  test('composants partagés sans style codé en dur', () {
    final v = scanFiles(dartFilesIn('lib/design/widgets'), rules: styleRules);
    expect(v, isEmpty, reason: v.join('\n'));
  });

  test('logique de risque unique (D-03)', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.replaceAll('\\', '/').endsWith('lib/design/risk.dart'));
    for (final f in files) {
      final content = f.readAsStringSync();
      expect(content.contains('_riskColor'), isFalse, reason: f.path);
      expect(
        RegExp(r"contains\('s[ée]rieux'\)").hasMatch(content),
        isFalse,
        reason: f.path,
      );
    }
    expect(
      File('lib/design/risk.dart').readAsStringSync(),
      contains('static RiskLevel fromText('),
    );
  });

  test('rouge de marque supprimé (D-01, D-02)', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final f in files) {
      expect(
        f.readAsStringSync().toLowerCase().contains('cc1421'),
        isFalse,
        reason: f.path,
      );
    }
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('theme: AppTheme.light'));
    expect(main, contains('darkTheme: AppTheme.dark'));
  });

  test('police Inter embarquée (D-05)', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('family: Inter'));
    expect(pubspec, isNot(contains('google_fonts')));
  });
}
