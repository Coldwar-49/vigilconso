// Libellés affichés (10-01) : catégories, dates et accord du résultat de scan.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/services/scan_lookup_service.dart';
import 'package:vigiconso/utils/display_labels.dart';
import 'package:vigiconso/widgets/scan_result_view.dart';

Future<void> _pumpResult(WidgetTester t, int total) => t.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: ScanResultView(
            result: ScanLookupResult(ScanOutcome.recalled,
                recalls: const [
                  {'libelle': 'Pizza'}
                ],
                gtin: '123',
                totalCount: total),
          ),
        ),
      ),
    ));

void main() {
  group('categoryLabel', () {
    test('valeur de l\'API : libellé accentué, casse ignorée', () {
      expect(categoryLabel('equipements de communication'),
          'Équipements de communication');
      expect(categoryLabel('Hygiène-Beauté'), 'Hygiène et beauté');
      expect(categoryLabel('ALIMENTATION'), 'Alimentation');
    });

    test('valeur inconnue : majuscule initiale ; vide : vide', () {
      expect(categoryLabel('jouets anciens'), 'Jouets anciens');
      expect(categoryLabel(''), '');
    });
  });

  group('formatDisplayDate', () {
    test('ISO, avec ou sans heure : dd/MM/yyyy', () {
      expect(formatDisplayDate('2026-01-15'), '15/01/2026');
      expect(formatDisplayDate('2026-01-15T10:30:00+00:00'), '15/01/2026');
      expect(formatDisplayDate('15/01/2026'), '15/01/2026');
    });

    test('illisible : valeur brute ; null : null', () {
      expect(formatDisplayDate('jusqu\'à épuisement'), 'jusqu\'à épuisement');
      expect(formatDisplayDate('aa/bb/cccc'), 'aa/bb/cccc');
      expect(formatDisplayDate(''), '');
      expect(formatDisplayDate(null), isNull);
    });
  });

  group('résultat de scan', () {
    testWidgets('un seul rappel non affiché : singulier', (t) async {
      await _pumpResult(t, 2);
      expect(find.text('1 autre rappel trouvé.'), findsOneWidget);
    });

    testWidgets('plusieurs : pluriel', (t) async {
      await _pumpResult(t, 4);
      expect(find.text('3 autres rappels trouvés.'), findsOneWidget);
    });
  });
}
