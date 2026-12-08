// Liens officiels de la fiche (09.1-02, B1) : ouverture externe, message en cas
// d'échec et déclaration `https` du manifeste Android.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/link.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';

import 'helpers/offline_overrides.dart';

const _page = 'https://rappel.conso.gouv.fr/fiche-rappel/123/interne';
const _pdf = 'https://rappel.conso.gouv.fr/affichettePDF/123/Internet';
const _failure = 'Impossible d\'ouvrir le lien.';

class _FakeLauncher extends UrlLauncherPlatform {
  _FakeLauncher({this.result = true, this.error});

  final bool result;
  final Object? error;
  final launched = <String>[];
  final modes = <PreferredLaunchMode>[];
  int canLaunchCalls = 0;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async {
    canLaunchCalls++;
    return false;
  }

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launched.add(url);
    modes.add(options.mode);
    if (error != null) throw error!;
    return result;
  }
}

Future<_FakeLauncher> _open(
  WidgetTester tester, {
  _FakeLauncher? launcher,
  String page = _page,
  String pdf = _pdf,
}) async {
  final fake = launcher ?? _FakeLauncher();
  final previous = UrlLauncherPlatform.instance;
  UrlLauncherPlatform.instance = fake;
  addTearDown(() => UrlLauncherPlatform.instance = previous);
  await tester.pumpWidget(ProviderScope(
    overrides: offlineTestOverrides(),
    child: MaterialApp(
      home: RappelDetailsPage(rappel: <String, dynamic>{
        'id': 1,
        'libelle': 'Produit',
        'lien_vers_la_fiche_rappel': page,
        'lien_vers_affichette_pdf': pdf,
      }),
    ),
  ));
  await tester.pumpAndSettle();
  return fake;
}

final _buttons = <String, (Finder, String)>{
  'Fiche officielle': (find.text('Fiche officielle'), _page),
  'Affichette PDF': (find.byTooltip('Affichette PDF'), _pdf),
};

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final MapEntry(key: name, value: (button, url)) in _buttons.entries) {
    testWidgets('$name : ouvre l\'URL hors de l\'application', (tester) async {
      final fake = await _open(tester);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(fake.launched, [url]);
      expect(fake.modes, [PreferredLaunchMode.externalApplication]);
      expect(fake.canLaunchCalls, 0);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('$name : message si l\'ouverture est refusée', (tester) async {
      await _open(tester, launcher: _FakeLauncher(result: false));
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text(_failure), findsOneWidget);
    });

    testWidgets('$name : message si l\'ouverture lève une erreur',
        (tester) async {
      await _open(tester,
          launcher: _FakeLauncher(error: Exception('aucune application')));
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text(_failure), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final url in [
    'javascript:alert(1)',
    'intent://x#Intent;end',
    'file:///etc/hosts',
    'rappel.conso.gouv.fr',
    'http://[',
  ]) {
    testWidgets('rien n\'est lancé pour « $url »', (tester) async {
      final fake = await _open(tester, page: url);
      await tester.tap(find.text('Fiche officielle'));
      await tester.pumpAndSettle();

      expect(fake.launched, isEmpty);
      expect(find.text(_failure), findsOneWidget);
    });
  }

  test('le manifeste Android déclare la visibilité des navigateurs', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final queries = RegExp(r'<queries>.*</queries>', dotAll: true)
        .firstMatch(manifest)![0]!;
    final intents = RegExp(r'<intent>.*?</intent>', dotAll: true)
        .allMatches(queries)
        .map((m) => m[0]!)
        .toList();

    expect(
      intents.where((i) =>
          i.contains('android.intent.action.VIEW') &&
          i.contains('android:scheme="https"')),
      hasLength(1),
    );
    expect(queries, contains('android.intent.action.PROCESS_TEXT'));
  });
}
