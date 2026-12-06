// Carte partagée entre la liste principale et le Fil, et tirer pour actualiser.
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/mes_alertes_provider.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/screens/mes_alertes_screen.dart';
import 'package:vigiconso/screens/rappel_screen.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'helpers/offline_overrides.dart';

const _rappel = Rappel(
  id: 1,
  libelle: 'Yaourt',
  marqueProduit: 'Marque',
  categorieProduit: 'alimentation',
  risquesEncourous: 'Listeria',
);

class _SpyNotifier extends RappelNotifier {
  final List<bool> forced = [];

  @override
  Future<List<Rappel>> build() async => const [_rappel];

  @override
  Future<void> refresh(
      {String categoryKey = 'all', bool forceRefresh = false}) async {
    forced.add(forceRefresh);
    state = const AsyncValue.data([_rappel]);
  }
}

Future<void> _mouseDragDown(WidgetTester tester) async {
  await tester.drag(find.text('Yaourt'), const Offset(0, 400),
      kind: PointerDeviceKind.mouse);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('le Fil affiche la carte complète', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...offlineTestOverrides(),
        mesAlertesProvider
            .overrideWith((ref) => const AsyncValue.data([_rappel])),
      ],
      child: const MaterialApp(home: Scaffold(body: MesAlertesScreen())),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(RappelCard), findsOneWidget);
    expect(find.text('alimentation'), findsOneWidget);
    expect(find.text('Listeria'), findsOneWidget);
    expect(find.text('NON LU'), findsOneWidget);
  });

  testWidgets('tirer à la souris actualise le Fil', (tester) async {
    var fetches = 0;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...offlineTestOverrides(),
        alertesRappelsProvider.overrideWith((ref) async {
          fetches++;
          return const [_rappel];
        }),
        mesAlertesProvider
            .overrideWith((ref) => ref.watch(alertesRappelsProvider)),
      ],
      child: const MaterialApp(home: Scaffold(body: MesAlertesScreen())),
    ));
    await tester.pumpAndSettle();
    expect(fetches, 1);
    await _mouseDragDown(tester);
    expect(fetches, 2);
  });

  testWidgets('tirer à la souris force l\'actualisation de la liste',
      (tester) async {
    final spy = _SpyNotifier();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...offlineTestOverrides(),
        rappelServiceProvider.overrideWith(() => spy),
      ],
      child: const MaterialApp(
        home: RappelListScreen(
            categoryKey: 'all', categoryTitle: 'Tous les rappels'),
      ),
    ));
    await tester.pumpAndSettle();
    spy.forced.clear();
    await _mouseDragDown(tester);
    expect(spy.forced, [true]);
  });
}
