import 'package:flutter_test/flutter_test.dart';
import '../helpers/style_scan.dart';

void main() {
  test('divers : aucun style ni composant codé en dur (D-06, DSGN-04)', () {
    final v = scanFiles(const [
      'lib/screens/onboarding_screen.dart',
      'lib/screens/contact_screen.dart',
      'lib/screens/about_screen.dart',
      'lib/screens/alertes_screen.dart',
      'lib/screens/mes_alertes_screen.dart',
      'lib/widgets/first_launch_offline_view.dart',
      'lib/widgets/offline_empty_state.dart',
      'lib/widgets/sync_status_bar.dart',
      'lib/widgets/offline_image.dart',
      'lib/widgets/app_menu.dart',
    ], rules: allRules);
    expect(v, isEmpty, reason: v.join('\n'));
  });
}
