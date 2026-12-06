import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/services/favorites_service.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('getFavorites sans donnée -> liste vide', () async {
    expect(await FavoritesService.getFavorites(), isEmpty);
  });

  test('addFavorite deux fois le même id -> un seul favori', () async {
    await FavoritesService.addFavorite({'id': 7, 'libelle': 'A'});
    await FavoritesService.addFavorite({'id': 7, 'libelle': 'A'});
    expect((await FavoritesService.getFavorites()).length, 1);
  });

  test('addFavorite sans id, même lien -> un seul favori (clé de repli)',
      () async {
    final r = {'lien_vers_la_fiche_rappel': 'https://x/fiche/1'};
    await FavoritesService.addFavorite(r);
    await FavoritesService.addFavorite(Map<String, dynamic>.from(r));
    expect((await FavoritesService.getFavorites()).length, 1);
  });

  test('deux ids distincts -> 2 favoris, ordre conservé', () async {
    await FavoritesService.addFavorite({'id': 1, 'libelle': 'A'});
    await FavoritesService.addFavorite({'id': 2, 'libelle': 'B'});
    final favs = await FavoritesService.getFavorites();
    expect(favs.map((f) => f['libelle']).toList(), ['A', 'B']);
  });

  test('removeFavorite d\'un id absent ne change rien', () async {
    await FavoritesService.addFavorite({'id': 1, 'libelle': 'A'});
    await FavoritesService.removeFavorite('999');
    expect((await FavoritesService.getFavorites()).length, 1);
  });

  test('removeFavorite d\'un id existant', () async {
    await FavoritesService.addFavorite({'id': 1, 'libelle': 'A'});
    await FavoritesService.removeFavorite('1');
    expect(await FavoritesService.getFavorites(), isEmpty);
    expect(await FavoritesService.isFavorite('1'), isFalse);
  });

  test('persistance dans SharedPreferences', () async {
    await FavoritesService.addFavorite({'id': 42, 'libelle': 'P'});
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('favorites'), contains('42'));
    final favs = await FavoritesService.getFavorites();
    expect(favs.single['id'], 42);
    expect(await FavoritesService.isFavorite('42'), isTrue);
  });

  test('JSON corrompu : FormatException (comportement actuel)', () async {
    // Comportement actuel documenté : JSON corrompu non géré (fragilité
    // signalée dans 06-03, aucune correction dans cette phase).
    SharedPreferences.setMockInitialValues({'favorites': 'pas du json'});
    expect(FavoritesService.getFavorites(), throwsA(isA<FormatException>()));
  });
}
