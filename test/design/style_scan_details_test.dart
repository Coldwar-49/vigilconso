import 'package:flutter_test/flutter_test.dart';
import '../helpers/style_scan.dart';

void main() {
  test('détails/favoris/liste : aucun style ni composant codé en dur (D-06, DSGN-04)', () {
    final v = scanFiles(const [
      'lib/screens/rappel_details_page.dart',
      'lib/screens/favorites_screen.dart',
      'lib/screens/rappel_screen.dart',
    ], rules: allRules);
    expect(v, isEmpty, reason: v.join('\n'));
  });
}
