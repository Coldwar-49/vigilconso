// Textes Material en français (10-01, D-09).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/main.dart';
import 'package:vigiconso/screens/onboarding_screen.dart';

import 'helpers/offline_overrides.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('locale fr_FR et textes Material en français', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: offlineTestOverrides(),
      child: const RappelConsoApp(showOnboarding: true),
    ));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(OnboardingScreen));
    expect(Localizations.localeOf(context), const Locale('fr', 'FR'));
    expect(MaterialLocalizations.of(context).backButtonTooltip, 'Retour');
  });
}
