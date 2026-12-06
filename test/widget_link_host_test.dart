import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/widgets/widget_link_host.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/test_database.dart';

class _Store extends LocalRappelStore {
  _Store() : super(newTestDatabase());
  @override
  Future<Map<String, dynamic>?> findById(int id) async {
    if (id == 1 || id == 2) return {'id': id, 'libelle': 'Produit $id'};
    return null;
  }
}

void main() {
  late GlobalKey<NavigatorState> key;
  late StreamController<Uri?> clicks;

  setUp(() {
    key = GlobalKey<NavigatorState>();
    clicks = StreamController<Uri?>.broadcast();
  });
  tearDown(() => clicks.close());

  Future<void> pump(
    WidgetTester tester, {
    Uri? initial,
    bool enabled = true,
    LocalRappelStore? store,
  }) async {
    await tester.pumpWidget(ProviderScope(
      overrides: offlineTestOverrides(store: store ?? _Store()),
      child: MaterialApp(
        navigatorKey: key,
        home: const Scaffold(body: Text('accueil')),
        builder: (context, child) => WidgetLinkHost(
          enabled: enabled,
          navigatorKey: key,
          initialLink: () async => initial,
          clicks: () => clicks.stream,
          child: child!,
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('lien initial valide : ouvre la fiche, retour -> accueil',
      (tester) async {
    await pump(tester, initial: Uri.parse('vigilconso://rappel?id=1'));
    await tester.pumpAndSettle();
    expect(find.byType(RappelDetailsPage), findsOneWidget);
    key.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.byType(RappelDetailsPage), findsNothing);
    expect(find.text('accueil'), findsOneWidget);
  });

  testWidgets('id inconnu / invalide / null / home : aucune navigation',
      (tester) async {
    await pump(tester);
    for (final u in [
      Uri.parse('vigilconso://rappel?id=999'),
      Uri.parse('vigilconso://rappel?id=abc'),
      Uri.parse('https://evil.example/rappel?id=1'),
      Uri.parse('vigilconso://home'),
      null,
    ]) {
      clicks.add(u);
      await tester.pumpAndSettle();
      expect(find.byType(RappelDetailsPage), findsNothing, reason: '$u');
    }
  });

  testWidgets('clic chaud sur une fiche : une seule fiche en pile',
      (tester) async {
    await pump(tester, initial: Uri.parse('vigilconso://rappel?id=1'));
    await tester.pumpAndSettle();
    clicks.add(Uri.parse('vigilconso://rappel?id=2'));
    await tester.pumpAndSettle();
    expect(find.byType(RappelDetailsPage), findsOneWidget);
    key.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('accueil'), findsOneWidget);
  });

  testWidgets('enabled=false : aucune navigation', (tester) async {
    await pump(tester,
        initial: Uri.parse('vigilconso://rappel?id=1'), enabled: false);
    clicks.add(Uri.parse('vigilconso://rappel?id=2'));
    await tester.pumpAndSettle();
    expect(find.byType(RappelDetailsPage), findsNothing);
  });

  testWidgets(
      'lien initial pendant onboarding : ouvert quand enabled passe à true',
      (tester) async {
    final store = _Store();
    final uri = Uri.parse('vigilconso://rappel?id=1');
    await pump(tester, initial: uri, enabled: false, store: store);
    await tester.pumpAndSettle();
    expect(find.byType(RappelDetailsPage), findsNothing);
    await pump(tester, initial: uri, store: store);
    await tester.pumpAndSettle();
    expect(find.byType(RappelDetailsPage), findsOneWidget);
  });

  testWidgets(
      'clic pendant onboarding : le dernier clic est ouvert à l activation',
      (tester) async {
    final store = _Store();
    await pump(tester, enabled: false, store: store);
    clicks.add(Uri.parse('vigilconso://rappel?id=2'));
    await tester.pumpAndSettle();
    expect(find.byType(RappelDetailsPage), findsNothing);
    await pump(tester, store: store);
    await tester.pumpAndSettle();
    expect(find.byType(RappelDetailsPage), findsOneWidget);
    expect(find.text('Produit 2'), findsWidgets);
  });
}
