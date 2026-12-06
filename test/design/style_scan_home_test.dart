import 'package:flutter_test/flutter_test.dart';
import '../helpers/style_scan.dart';

void main() {
  test('home_screen.dart : aucun style ni composant codé en dur (D-06, DSGN-04)', () {
    final v = scanFiles(const ['lib/screens/home_screen.dart'], rules: allRules);
    expect(v, isEmpty, reason: v.join('\n'));
  });
  test('categories_screen.dart : aucun style ni composant codé en dur (D-06, DSGN-04)', () {
    final v = scanFiles(const ['lib/screens/categories_screen.dart'], rules: allRules);
    expect(v, isEmpty, reason: v.join('\n'));
  });
}
