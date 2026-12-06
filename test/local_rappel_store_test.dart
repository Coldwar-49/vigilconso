import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/data/app_database.dart';
import 'package:vigiconso/data/local_rappel_store.dart';

import 'helpers/test_database.dart';

Map<String, dynamic> rec(
  int id, {
  String date = '2026-11-25',
  String marque = 'Marque',
  String cat = 'alimentation',
  String libelle = 'Produit',
  Map<String, dynamic>? extra,
}) =>
    {
      'id': id,
      'date_publication': date,
      'marque_produit': marque,
      'categorie_produit': cat,
      'libelle': libelle,
      ...?extra,
    };

void main() {
  late AppDatabase db;
  late LocalRappelStore store;

  setUp(() {
    db = newTestDatabase();
    store = LocalRappelStore(db);
  });
  tearDown(() => db.close());

  Future<void> seed(List<Map<String, dynamic>> r,
      [Map<int, Set<String>> g = const {}, DateTime? at]) {
    return store.replaceSnapshot(
      records: r,
      gtinsByRecallId: g,
      syncedAtUtc: at ?? DateTime.utc(2026, 12, 1),
    );
  }

  test('replaceSnapshot purge et lastSuccessAt', () async {
    await seed([rec(1), rec(2), rec(3)]);
    expect(await store.count(), 3);
    final t2 = DateTime.utc(2026, 12, 2, 10);
    await seed([rec(4), rec(5)], const {}, t2);
    expect(await store.count(), 2);
    final all = await store.allRaw();
    expect(all.map((e) => e['id']), isNot(contains(1)));
    expect(await store.lastSuccessAt(), t2);
    expect(await store.isEmpty(), isFalse);
  });

  test('lastSuccessAt null sur base vide', () async {
    expect(await store.lastSuccessAt(), isNull);
    expect(await store.isEmpty(), isTrue);
  });

  test('raw aller-retour', () async {
    await seed([
      rec(1, extra: {
        'sous_categorie_produit': 'Lait',
        'distributeurs': 'Leclerc',
        'identification_produits': ['a\$b', 'c'],
      })
    ]);
    final r = (await store.latest()).single;
    expect(r['sous_categorie_produit'], 'Lait');
    expect(r['distributeurs'], 'Leclerc');
    expect(r['identification_produits'], ['a\$b', 'c']);
  });

  test('byCategory', () async {
    await seed([
      rec(1, date: '2026-11-20'),
      rec(2, date: '2026-11-28', cat: 'Automobiles et moyens de déplacement'),
      rec(3,
          date: '2026-11-22',
          cat: 'Autres',
          extra: {'sous_categorie_produit': 'Produits alimentaires'}),
    ]);
    final all = await store.byCategory('all');
    expect(all.map((e) => e['id']), [2, 3, 1]);
    final old = await store.byCategory('all', newestFirst: false);
    expect(old.map((e) => e['id']), [1, 3, 2]);
    expect((await store.byCategory('automobile')).map((e) => e['id']), [2]);
    expect((await store.byCategory('alimentation')).map((e) => e['id']),
        [3, 1]);
  });

  test('search texte et dates', () async {
    await seed([
      rec(1, date: '2026-11-10', libelle: 'Chocolat Nestlé'),
      rec(2, date: '2026-11-25', marque: 'NESTLE'),
      rec(3, date: '2026-11-26', extra: {'modeles_ou_references': 'nestle X'}),
      rec(4, date: '2026-12-01', libelle: 'Autre'),
    ]);
    expect((await store.search(query: 'nestl')).map((e) => e['id']).toSet(),
        {1, 2, 3});
    final ranged = await store.search(dateFrom: '2026-11-20', dateTo: '2026-11-30');
    expect(ranged.map((e) => e['id']).toSet(), {2, 3});
    final inclusive = await store.search(dateFrom: '2026-12-01', dateTo: '2026-12-01');
    expect(inclusive.map((e) => e['id']), [4]);
  });

  test('subscribed', () async {
    await seed([
      rec(1, marque: 'Nestlé'),
      rec(2, cat: 'bébés-enfants (hors alimentaire)', marque: 'X'),
      rec(3, marque: 'Y', cat: 'autres'),
    ]);
    final r = await store.subscribed(
        brands: ['Nestlé'], categories: ['bebe_enfant']);
    expect(r.map((e) => e['id']).toSet(), {1, 2});
    expect(await store.subscribed(brands: [], categories: []), isEmpty);
  });

  test('findByGtin', () async {
    await seed([rec(1), rec(2)], {
      1: {'200837000000'},
      2: {'3017620422003'},
    });
    expect((await store.findByGtin('200837000000')).single['id'], 1);
    expect(await store.findByGtin('999'), isEmpty);
  });

  test('brandSuggestions', () async {
    await seed([
      rec(1, marque: 'Nestlé'),
      rec(2, marque: 'nestle'),
      rec(3, marque: 'Nestlé'),
      rec(4, marque: 'Danone'),
    ]);
    final s = await store.brandSuggestions('nes');
    expect(s.length, 2);
    expect(s, everyElement(predicate<String>((b) => b.toLowerCase().startsWith('nest'))));
    expect(await store.brandSuggestions('nes', limit: 1), hasLength(1));
  });

  test('findById', () async {
    await seed([rec(1), rec(2, libelle: 'Deux')]);
    final r = await store.findById(2);
    expect(r?['libelle'], 'Deux');
    expect(await store.findById(99), isNull);
  });
}
