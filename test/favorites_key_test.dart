import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/services/favorites_service.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('favoriteKey priorities', () {
    expect(FavoritesService.favoriteKey({'id': 42, 'libelle': 'X'}), '42');
    expect(
        FavoritesService.favoriteKey(
            {'id': 0, 'lien_vers_la_fiche_rappel': 'https://a', 'libelle': 'X'}),
        'https://a');
    expect(FavoritesService.favoriteKey({'libelle': 'X'}), 'X');
    expect(FavoritesService.favoriteKey({}), '');
  });

  test('add with id -> isFavorite -> remove', () async {
    final r = {'id': 42, 'libelle': 'X'};
    await FavoritesService.addFavorite(r);
    final key = FavoritesService.favoriteKey(r);
    expect(await FavoritesService.isFavorite(key), isTrue);
    await FavoritesService.removeFavorite(key);
    expect(await FavoritesService.getFavorites(), isEmpty);
  });

  test('legacy favorite without id', () async {
    SharedPreferences.setMockInitialValues({
      'favorites': '[{"libelle":"Old","marque_produit":"M"}]',
    });
    expect(await FavoritesService.isFavorite('Old'), isTrue);
    await FavoritesService.removeFavorite('Old');
    expect(await FavoritesService.getFavorites(), isEmpty);
  });

  test('legacy favorite with id 0 and lien', () async {
    SharedPreferences.setMockInitialValues({
      'favorites':
          '[{"id":0,"lien_vers_la_fiche_rappel":"https://a","libelle":"L"}]',
    });
    final m = {'id': 0, 'lien_vers_la_fiche_rappel': 'https://a', 'libelle': 'L'};
    expect(await FavoritesService.isFavorite('https://a'), isTrue);
    await FavoritesService.toggleFavorite(m);
    expect(await FavoritesService.getFavorites(), isEmpty);
  });

  test('toggle twice leaves list unchanged', () async {
    final m = {'id': 7, 'libelle': 'Z'};
    await FavoritesService.toggleFavorite(m);
    await FavoritesService.toggleFavorite(m);
    expect(await FavoritesService.getFavorites(), isEmpty);
  });
}
