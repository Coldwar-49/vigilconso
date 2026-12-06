import 'package:flutter_test/flutter_test.dart';
import '../helpers/style_scan.dart';

void main() {
  test('cartes et scan : aucun style ni composant codé en dur (D-06, DSGN-04)',
      () {
    final v = scanFiles(const [
      'lib/widgets/rappel_card.dart',
      'lib/widgets/shimmer_loading.dart',
      'lib/widgets/scan_result_view.dart',
      'lib/screens/barcode_scanner.dart',
    ], rules: allRules);
    expect(v, isEmpty, reason: v.join('\n'));
  });
}
