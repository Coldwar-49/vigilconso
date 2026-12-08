// Lien vers la liste des produits (09.1 CR-01) : proposé dans « Lots concernés »
// et conservé par le cache local et les favoris.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/link.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/favorites_service.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/test_database.dart';

const _field = 'lien_vers_la_liste_des_produits';
const _url = 'https://rappel.conso.gouv.fr/document/abc/interne/listedesproduits';
const _failure = 'Impossible d\'ouvrir le lien.';
const _attached = r'$voir liste des produits en pièce jointe$non concerné$$';

class _FakeLauncher extends UrlLauncherPlatform {
  _FakeLauncher({this.result = true});

  final bool result;
  final launched = <String>[];
  final modes = <PreferredLaunchMode>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launched.add(url);
    modes.add(options.mode);
    return result;
  }
}

Future<_FakeLauncher> _open(
  WidgetTester tester, {
  String? url = _url,
  List<String>? products = const [_attached],
  bool result = true,
  SyncStatus status = const SyncStatus(),
}) async {
  final fake = _FakeLauncher(result: result);
  final previous = UrlLauncherPlatform.instance;
  UrlLauncherPlatform.instance = fake;
  addTearDown(() => UrlLauncherPlatform.instance = previous);
  await tester.pumpWidget(ProviderScope(
    overrides: offlineTestOverrides(initial: status),
    child: MaterialApp(
      home: RappelDetailsPage(rappel: <String, dynamic>{
        'id': 1,
        'libelle': 'Produit',
        'identification_produits': products,
        _field: url,
      }),
    ),
  ));
  await tester.pumpAndSettle();
  return fake;
}

Future<void> _tapList(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Liste des produits'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Liste des produits'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('ouvre la liste hors de l\'application', (tester) async {
    final fake = await _open(tester);
    await _tapList(tester);

    expect(fake.launched, [_url]);
    expect(fake.modes, [PreferredLaunchMode.externalApplication]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('proposée même sans identification des produits',
      (tester) async {
    await _open(tester, products: null);

    expect(find.text('Lots concernés'), findsOneWidget);
    expect(find.text('Liste des produits'), findsOneWidget);
  });

  testWidgets('aucun bouton sans lien', (tester) async {
    await _open(tester, url: null);

    expect(find.text('Lots concernés'), findsOneWidget);
    expect(find.text('Liste des produits'), findsNothing);
  });

  testWidgets('message si l\'ouverture est refusée', (tester) async {
    await _open(tester, result: false);
    await _tapList(tester);

    expect(find.text(_failure), findsOneWidget);
  });

  testWidgets('rien n\'est lancé hors http et https', (tester) async {
    final fake = await _open(tester, url: 'javascript:alert(1)');
    await _tapList(tester);

    expect(fake.launched, isEmpty);
    expect(find.text(_failure), findsOneWidget);
  });

  testWidgets('désactivée hors ligne', (tester) async {
    final fake =
        await _open(tester, status: const SyncStatus(offline: true));
    await _tapList(tester);

    expect(fake.launched, isEmpty);
  });

  test('le lien survit au modèle, aux favoris et à la base locale', () async {
    final record = <String, dynamic>{'id': 7, 'libelle': 'P', _field: _url};

    await FavoritesService.addFavorite(Rappel.fromJson(record).toJson());
    final favorite = (await FavoritesService.getFavorites()).single;
    expect(Rappel.fromJson(favorite).toJson()[_field], _url);

    final db = newTestDatabase();
    addTearDown(db.close);
    final store = LocalRappelStore(db);
    await store.replaceSnapshot(
      records: [record],
      gtinsByRecallId: const {},
      syncedAtUtc: DateTime.utc(2026, 12, 8),
    );
    expect((await store.findById(7))![_field], _url);
  });
}
