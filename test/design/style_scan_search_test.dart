import 'package:flutter_test/flutter_test.dart';
import '../helpers/style_scan.dart';

void main() {
  test('search_screen.dart : aucun style ni composant codé en dur (D-06, DSGN-04)', () {
    final v = scanFiles(const ['lib/screens/search_screen.dart'], rules: allRules);
    expect(v, isEmpty, reason: v.join('\n'));
  });
  test('filter_panel.dart : aucun style ni composant codé en dur (D-06, DSGN-04)', () {
    final v = scanFiles(const ['lib/widgets/filter_panel.dart'], rules: allRules);
    expect(v, isEmpty, reason: v.join('\n'));
  });
}
