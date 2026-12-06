// L'accueil ne doit pas lever d'erreur de mise en page pendant le chargement.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/screens/home_screen.dart';

import 'helpers/offline_overrides.dart';

void main() {
  for (final size in const [Size(800, 600), Size(1280, 720)]) {
    testWidgets('chargement sans erreur en ${size.width.toInt()} px',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final pending = Completer<http.Response>();

      await http.runWithClient(() async {
        await tester.pumpWidget(
            ProviderScope(
            overrides: offlineTestOverrides(),
            child: const MaterialApp(home: HomeScreen())));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);

        pending.complete(http.Response('{"results": []}', 200));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 20));
      }, () => MockClient((_) => pending.future));
    });
  }
}
