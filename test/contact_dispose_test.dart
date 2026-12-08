// WR-06 : quitter l'écran Contact pendant l'envoi ne doit rien lever.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vigiconso/screens/contact_screen.dart';

void main() {
  for (final (name, answer) in [
    (
      'succès',
      (Completer<http.Response> c) =>
          c.complete(http.Response('{"message": "ok"}', 200))
    ),
    (
      'refus du serveur',
      (Completer<http.Response> c) => c.complete(http.Response('{}', 500))
    ),
    (
      'erreur réseau',
      (Completer<http.Response> c) =>
          c.completeError(http.ClientException('offline'))
    ),
  ]) {
    testWidgets('écran fermé pendant l\'envoi, $name : aucune exception',
        (t) async {
      t.view.physicalSize = const Size(800, 2000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final response = Completer<http.Response>();
      await http.runWithClient(() async {
        await t.pumpWidget(const MaterialApp(home: ContactScreen()));
        final fields = find.byType(TextFormField);
        await t.enterText(fields.at(0), 'Jeanne Martin');
        await t.enterText(fields.at(1), 'jeanne@example.com');
        await t.enterText(fields.at(2), 'Question');
        await t.enterText(fields.at(3), 'Un message assez long.');
        await t.tap(find.text('Envoyer le message'));
        await t.pump();
        expect(find.text('Envoi en cours...'), findsOneWidget);

        await t.pumpWidget(const SizedBox());
        answer(response);
        await t.pump();
        expect(t.takeException(), isNull);
      }, () => MockClient((_) => response.future));
    });
  }
}
