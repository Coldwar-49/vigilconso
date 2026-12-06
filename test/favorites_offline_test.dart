import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/favorites_provider.dart';
import 'package:vigiconso/screens/favorites_screen.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/favorites_service.dart';
import 'package:vigiconso/services/image_store.dart';
import 'package:vigiconso/widgets/offline_image.dart';
import 'package:vigiconso/widgets/rappel_card.dart';

import 'helpers/fake_connectivity.dart';
import 'helpers/offline_overrides.dart';

class _RecordingImageStore extends ImageStore {
  final List<List<String>> batches = [];
  bool throwOnDownloadAll = false;

  @override
  Future<String?> localPath(String url) async => null;

  @override
  Future<String?> download(String url) async => null;

  @override
  Future<void> downloadAll(Iterable<String> urls, {int concurrency = 4}) async {
    batches.add(urls.toList());
    if (throwOnDownloadAll) throw Exception('disk full');
  }
}

const _rappel = <String, dynamic>{
  'id': 42,
  'reference_fiche': 'RC-42',
  'libelle': 'Yaourt',
  'marque_produit': 'Nestlé',
  'date_publication': '2026-01-15',
  'lien_vers_la_fiche_rappel': 'https://rappel.conso.gouv.fr/fiche/42',
  'lien_vers_affichette_pdf': 'https://rappel.conso.gouv.fr/pdf/42',
  'liens_vers_les_images':
      'https://img.example/a.jpg|https://img.example/b.jpg|https://img.example/c.jpg',
};

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('D-19 téléchargement à l\'ajout en favori', () {
    late _RecordingImageStore store;
    late ProviderContainer container;

    setUp(() {
      store = _RecordingImageStore();
      container = ProviderContainer(
        overrides: offlineTestOverrides(
          imageStore: store,
          connectivity: FakeConnectivity([ConnectivityResult.mobile]),
        ),
      );
      addTearDown(container.dispose);
    });

    test('ajout : renvoie true et télécharge les 3 images (même en mobile)',
        () async {
      final now =
          await container.read(favoritesProvider.notifier).toggle(_rappel);
      expect(now, isTrue);
      expect(store.batches, [
        [
          'https://img.example/a.jpg',
          'https://img.example/b.jpg',
          'https://img.example/c.jpg',
        ]
      ]);
    });

    test('retrait : renvoie false et ne télécharge rien', () async {
      final n = container.read(favoritesProvider.notifier);
      await n.toggle(_rappel);
      store.batches.clear();
      expect(await n.toggle(_rappel), isFalse);
      expect(store.batches, isEmpty);
    });

    test('un échec de downloadAll ne casse pas le favori', () async {
      store.throwOnDownloadAll = true;
      final now =
          await container.read(favoritesProvider.notifier).toggle(_rappel);
      expect(now, isTrue);
      expect(
          await FavoritesService.isFavorite(
              FavoritesService.favoriteKey(Map<String, dynamic>.from(_rappel))),
          isTrue);
    });
  });

  group('page de détails', () {
    Widget app(List<Override> o) => ProviderScope(
          overrides: o,
          child: const MaterialApp(home: RappelDetailsPage(rappel: _rappel)),
        );

    testWidgets('le coeur passe par favoritesProvider', (tester) async {
      final store = _RecordingImageStore();
      final container = ProviderContainer(
          overrides: offlineTestOverrides(imageStore: store));
      addTearDown(container.dispose);
      container.listen(favoritesProvider, (_, __) {});
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: RappelDetailsPage(rappel: _rappel)),
      ));
      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('Ajouter aux favoris'));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();
      expect(find.text('Ajouté aux favoris'), findsOneWidget);
      final favs = await tester.runAsync(
          () => container.read(favoritesProvider.future));
      expect(favs, hasLength(1));
      expect(store.batches, hasLength(1));
    });

    testWidgets('hors ligne : boutons liens désactivés + légende',
        (tester) async {
      await tester.pumpWidget(app(offlineTestOverrides(
          initial: const SyncStatus(offline: true))));
      await tester.pump();
      expect(find.text('Liens disponibles avec une connexion'),
          findsOneWidget);
      final official = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(official.onPressed, isNull);
      final pdf = tester.widget<IconButton>(
          find.widgetWithIcon(IconButton, Icons.picture_as_pdf_outlined));
      expect(pdf.onPressed, isNull);
      expect(find.text('Dates clés'), findsOneWidget);
    });

    testWidgets('en ligne : boutons actifs, pas de légende', (tester) async {
      await tester.pumpWidget(app(offlineTestOverrides()));
      await tester.pump();
      expect(find.text('Liens disponibles avec une connexion'), findsNothing);
      final official = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(official.onPressed, isNotNull);
    });

    testWidgets('les images passent par OfflineImage', (tester) async {
      await tester.pumpWidget(app(offlineTestOverrides()));
      await tester.pump();
      expect(find.byType(OfflineImage), findsWidgets);
    });
  });

  group('favoris et cartes', () {
    testWidgets('RappelCard affiche une OfflineImage', (tester) async {
      await tester.pumpWidget(ProviderScope(
        overrides: offlineTestOverrides(),
        child: MaterialApp(
          home: Scaffold(
            body: RappelCard(
              rappel: _rappel,
              isRead: false,
              onTap: () {},
            ),
          ),
        ),
      ));
      await tester.pump();
      expect(find.byType(OfflineImage), findsOneWidget);
    });

    testWidgets('FavoritesScreen affiche une OfflineImage', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(
          () => FavoritesService.toggleFavorite(Map.of(_rappel)));
      await tester.pumpWidget(ProviderScope(
        overrides: offlineTestOverrides(),
        child: const MaterialApp(home: FavoritesScreen()),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump();
      expect(find.byType(OfflineImage), findsOneWidget);
    });
  });
}
