import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/design/app_typography.dart';
import 'package:vigiconso/design/font_license.dart';

void main() {
  const files = [
    'Inter-Regular.ttf',
    'Inter-Medium.ttf',
    'Inter-SemiBold.ttf',
    'Inter-Bold.ttf',
  ];

  test('pubspec déclare Inter sans google_fonts', () {
    final s = File('pubspec.yaml').readAsStringSync();
    expect(s, contains('family: Inter'));
    for (final f in files) {
      expect(s, contains('asset: assets/fonts/$f'));
    }
    expect(s, isNot(contains('google_fonts')));
  });

  test('TTF présents, taille et signature valides', () {
    for (final f in files) {
      final file = File('assets/fonts/$f');
      expect(file.existsSync(), isTrue, reason: f);
      expect(file.lengthSync(), greaterThan(100000), reason: f);
      final h = file.openSync().readSync(4);
      final ok = (h[0] == 0 && h[1] == 1 && h[2] == 0 && h[3] == 0) ||
          String.fromCharCodes(h) == 'true' ||
          String.fromCharCodes(h) == 'OTTO';
      expect(ok, isTrue, reason: f);
    }
  });

  test('aucune référence à une police distante dans lib/', () {
    for (final e in Directory('lib').listSync(recursive: true)) {
      if (e is File && e.path.endsWith('.dart')) {
        final s = e.readAsStringSync();
        expect(s, isNot(contains('fonts.googleapis.com')), reason: e.path);
        expect(s, isNot(contains('google_fonts')), reason: e.path);
      }
    }
  });

  test('nom de famille cohérent', () {
    expect(AppTypography.fontFamily, 'Inter');
  });

  testWidgets('licence OFL en asset et enregistrée', (tester) async {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    expect(text, contains('SIL OPEN FONT LICENSE'));
    registerFontLicenses();
    final entries = await LicenseRegistry.licenses.toList();
    expect(entries.any((e) => e.packages.contains('Inter')), isTrue);
  });
}
