// Version et informations d'À propos (10-01, D-01 à D-03 et D-07).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/screens/about_screen.dart';
import 'package:vigiconso/utils/constants.dart';

void main() {
  test('appVersion concorde avec pubspec.yaml', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((l) => l.startsWith('version:'));
    final version = line.substring('version:'.length).trim();

    expect(version, '2.1.0+3');
    expect(AppConstants.appVersion, version.split('+').first);
  });

  testWidgets('À propos : version, description et e-mail seul', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 3000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    await tester.pump();

    expect(find.text('Version 2.1.0'), findsOneWidget);
    expect(
        find.text(
            'VigilConso vous informe des rappels de produits en France. Recherchez un produit, scannez son code-barres et suivez des marques ou des catégories pour être alerté. Données publiques RappelConso ; application non officielle.'),
        findsOneWidget);
    expect(find.text('E-mail : vigilconso@gmail.com'), findsOneWidget);
    expect(find.textContaining('Développé par l\'équipe VigilConso'),
        findsOneWidget);
    expect(find.textContaining('vigiconso.fr'), findsNothing);
    expect(find.textContaining('Site web'), findsNothing);
  });

  test('aucun autre écran n\'affiche de numéro de version', () {
    final shown = RegExp(r'''['"][^'"\n]*Version [\d$]''');
    final offenders = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.endsWith('about_screen.dart'))
        .where((f) => shown.hasMatch(f.readAsStringSync()))
        .map((f) => f.path)
        .toList();

    expect(offenders, isEmpty);
  });
}
