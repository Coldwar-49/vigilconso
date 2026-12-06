import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/design/app_theme.dart';

/// Pompe [child] dans un MaterialApp utilisant AppTheme (clair ou sombre),
/// avec un facteur d'agrandissement du texte optionnel, dans une largeur de 360.
Future<void> pumpThemed(WidgetTester tester, Widget child,
    {Brightness brightness = Brightness.light,
    double textScale = 1.0,
    double width = 360}) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    builder: (context, inner) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: inner!,
    ),
    home: Scaffold(body: Center(child: SizedBox(width: width, child: child))),
  ));
  await tester.pump();
}
