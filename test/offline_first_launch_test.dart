import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/widgets/first_launch_offline_view.dart';

void main() {
  Widget wrap(Widget w) => MaterialApp(home: Scaffold(body: w));

  testWidgets('affiche le message D-08 et appelle onRetry', (t) async {
    var n = 0;
    await t.pumpWidget(wrap(FirstLaunchOfflineView(onRetry: () => n++)));
    expect(find.text('Connectez-vous une première fois pour télécharger les rappels'), findsOneWidget);
    expect(find.textContaining('reprendra automatiquement'), findsOneWidget);
    await t.tap(find.text('Réessayer'));
    expect(n, 1);
  });

  testWidgets('retrying désactive le bouton et montre un indicateur', (t) async {
    var n = 0;
    await t.pumpWidget(wrap(FirstLaunchOfflineView(onRetry: () => n++, retrying: true)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await t.tap(find.text('Réessayer'), warnIfMissed: false);
    expect(n, 0);
  });
}
