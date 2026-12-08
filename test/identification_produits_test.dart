// Analyse de `identification_produits` (09.1-02, B2) : exemples réels de l'API,
// format `identifiant$lot$type de date$date début$date fin`.
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/utils/identification_produits.dart';

IdentificationLine _l(String label, String value) =>
    (label: label, value: value);

/// Lignes du seul élément `item`.
List<IdentificationLine> _one(String item) =>
    parseIdentificationProduits([item]).single;

void main() {
  test('code-barres, lot et date limite de consommation', () {
    expect(
        _one(r'3459860005460$26334074$date limite de consommation$2027-01-29$'),
        [
          _l('Code-barres', '3459860005460'),
          _l('Lot', '26334074'),
          _l('Date limite de consommation', '29/01/2027'),
        ]);
  });

  test('une période de dates, une seule date si elles sont égales', () {
    expect(
      _one(r'3334660554731$33526$date limite de consommation$2026-12-01$2026-12-07')
          .last,
      _l('Date limite de consommation', 'du 01/12/2026 au 07/12/2026'),
    );
    expect(
      _one(r'$$date limite de consommation$2026-12-01$2026-12-01'),
      [_l('Date limite de consommation', '01/12/2026')],
    );
  });

  test('chaque type de date connu garde son libellé', () {
    expect(_one(r'$$date de durabilité minimale$2027-03-01$'),
        [_l('Date de durabilité minimale', '01/03/2027')]);
    expect(_one(r'$$date de consommation recommandée$2027-03-01$'),
        [_l('Date de consommation recommandée', '01/03/2027')]);
  });

  test('« non concerné » n\'est pas affiché', () {
    expect(_one(r'$tous les lots$non concerné$$'),
        [_l('Lot', 'tous les lots')]);
  });

  test('une période de vente est libellée « Vente »', () {
    expect(
      _one(
          r'0207648000000$vendu entre le 17/11/2026 et le 3/12/2026$non concerné$$'),
      [
        _l('Code-barres', '0207648000000'),
        _l('Vente', 'vendu entre le 17/11/2026 et le 3/12/2026'),
      ],
    );
    expect(_one(r'$Vendu en mai$$$'), [_l('Vente', 'Vendu en mai')]);
  });

  test('un texte de vente qui cite un lot reste libellé « Lot »', () {
    for (final lot in [
      'vendu entre le 26/05 et le 3/06/2026 (lot fournisseur 26052026)',
      "vendues en libre service : - date d'emballage : 22/02/2023 - "
          'date de péremption : 27/02/2023 - lot : chipo 21/02',
      'Vendus en mai, LOTS 12 et 13',
    ]) {
      expect(_one('\$$lot\$non concerné\$\$'), [_l('Lot', lot)]);
    }
  });

  test('un identifiant qui n\'est pas un code-barres est « Identification »',
      () {
    expect(_one(r'02.12.2024 - 16.03.2026$$$$'),
        [_l('Identification', '02.12.2024 - 16.03.2026')]);
    for (final code in ['1234567', '123456789', '12345678901', '123456789012345']) {
      expect(_one('$code\$\$\$\$'), [_l('Identification', code)]);
    }
    for (final code in ['12345678', '123456789012', '12345678901234']) {
      expect(_one('$code\$\$\$\$'), [_l('Code-barres', code)]);
    }
  });

  test('un lot sur plusieurs lignes est conservé en entier', () {
    expect(_one('5055175245041\$35/21\n36/21\n04/23\$non concerné\$\$'), [
      _l('Code-barres', '5055175245041'),
      _l('Lot', '35/21\n36/21\n04/23'),
    ]);
    final long = 'A' * 1000;
    expect(_one('\$$long\$\$\$'), [_l('Lot', long)]);
  });

  // Liste réelle de la fiche 2025-08-0209.
  const lots = [
    '35/21', '36/21', '09/22', '10/22', '11/22', '12/22', '15/22', //
    '16/22', '24/22', '29/22', '02/23', '03/23', '04/23',
  ];
  final split = [
    '5055175245041\$${lots.first}',
    ...lots.sublist(1, lots.length - 1),
    '${lots.last}\$non concerné\$\$',
  ];
  final joined = [
    _l('Code-barres', '5055175245041'),
    _l('Lot', lots.join('\n')),
  ];

  test('un produit réparti sur plusieurs éléments est recollé', () {
    expect(parseIdentificationProduits(split), [joined]);
    expect(parseIdentificationProduits([r'$A$$$', ...split, r'$B$$$']), [
      [_l('Lot', 'A')],
      joined,
      [_l('Lot', 'B')],
    ]);
  });

  test('des éléments incomplets qui ne forment pas 5 parties restent bruts',
      () {
    for (final raw in [
      [r'123$abc', 'def'],
      ['code 1', 'code 2'],
      split.sublist(0, split.length - 1),
    ]) {
      expect(parseIdentificationProduits(raw), [
        for (final item in raw) [_l('Information', item)],
      ]);
    }
  });

  test('un nombre de parties inattendu donne l\'élément brut', () {
    for (final raw in [
      'code rappel: 12',
      r'123$abc',
      r' 1$2$3$4 ',
      r'1$2$3$4$5$6',
    ]) {
      expect(_one(raw), [_l('Information', raw)]);
    }
  });

  test('types et dates inattendus ne sont pas perdus', () {
    expect(_one(r'$$date de vente$2026-12-01$'),
        [_l('Date', 'date de vente : 01/12/2026')]);
    expect(_one(r'$$$2026-12-01$'), [_l('Date', '01/12/2026')]);
    expect(_one(r'$$non concerné$2026-12-01$'), [_l('Date', '01/12/2026')]);
    expect(_one(r'$$date de vente$$'), [_l('Information', 'date de vente')]);
    expect(_one(r'$$date limite de consommation$$'),
        [_l('Information', 'date limite de consommation')]);
    expect(_one(r'$$date limite de consommation$fin 2026$'),
        [_l('Date limite de consommation', 'fin 2026')]);
    // Date impossible : réarrangée telle quelle, jamais « corrigée ».
    expect(_one(r'$$$2026-02-31$'), [_l('Date', '31/02/2026')]);
    expect(_one(r'$$$$2026-12-07'), [_l('Date', '07/12/2026')]);
  });

  test('sans information, rien', () {
    for (final raw in [
      null,
      <String>[],
      '',
      [r'$$$$'],
      [r'$$non concerné$$'],
      [null, '  '],
    ]) {
      expect(parseIdentificationProduits(raw), isEmpty, reason: '$raw');
    }
  });

  test('une liste par élément ; les éléments vides sont omis', () {
    expect(parseIdentificationProduits([r'$A$$$', r'$$$$', r'$B$$$']), [
      [_l('Lot', 'A')],
      [_l('Lot', 'B')],
    ]);
  });

  test('une chaîne seule est traitée comme un élément', () {
    expect(parseIdentificationProduits(r'$A$$$'), [
      [_l('Lot', 'A')],
    ]);
  });
}
