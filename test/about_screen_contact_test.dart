import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/screens/about_screen.dart';

void main() {
  testWidgets('A propos : adresse e-mail de contact correcte (CR-01)',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 3000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    await tester.pump();

    expect(find.textContaining('vigilconso@gmail.com'), findsOneWidget);
    expect(find.textContaining('gamil'), findsNothing);
  });
}
