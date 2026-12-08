/// Analyse du champ `identification_produits` de RappelConso.
///
/// Format d'un élément : `identifiant$lot$type de date$date début$date fin`.
/// Texte libre : tout ce qui n'est pas reconnu est rendu tel quel.
library;

typedef IdentificationLine = ({String label, String value});

const _knownDateTypes = {
  'date de durabilité minimale': 'Date de durabilité minimale',
  'date limite de consommation': 'Date limite de consommation',
  'date de consommation recommandée': 'Date de consommation recommandée',
};
const _notApplicable = 'non concerné';

final _barcode = RegExp(r'^(\d{8}|\d{12,14})$');
final _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
final _lotWord = RegExp(r'\blots?\b', caseSensitive: false);

/// Une liste de lignes par élément ; les éléments sans aucune information sont
/// omis. Accepte List, String ou null.
List<List<IdentificationLine>> parseIdentificationProduits(dynamic raw) {
  if (raw == null) return const [];
  final items = [
    for (final item in raw is List ? raw : [raw])
      if (item != null) item.toString(),
  ];
  return _joinSplitItems(items)
      .map(_parseItem)
      .where((lines) => lines.isNotEmpty)
      .toList();
}

/// L'API répartit parfois un seul produit sur plusieurs éléments consécutifs
/// (fiches 2025-08-0208 et 0209). Une suite d'éléments incomplets est recollée
/// ligne à ligne, seulement si elle forme exactement les 5 parties attendues.
List<String> _joinSplitItems(List<String> items) {
  final out = <String>[];
  final pending = <String>[];
  void flush() {
    final joined = pending.join('\n');
    out.addAll(joined.split(r'$').length == 5 ? [joined] : pending);
    pending.clear();
  }

  for (final item in items) {
    if (item.split(r'$').length < 5) {
      pending.add(item);
    } else {
      flush();
      out.add(item);
    }
  }
  flush();
  return out;
}

List<IdentificationLine> _parseItem(String item) {
  if (item.replaceAll(r'$', '').trim().isEmpty) return const [];
  final parts = item.split(r'$').map((p) => p.trim()).toList();
  if (parts.length != 5) return [(label: 'Information', value: item)];

  final [id, lot, type, start, end] = parts;
  final date = _dateLine(type, _formatDate(start), _formatDate(end));
  return [
    if (id.isNotEmpty)
      (
        label: _barcode.hasMatch(id) ? 'Code-barres' : 'Identification',
        value: id,
      ),
    if (lot.isNotEmpty)
      (
        // Une période de vente qui cite aussi un lot reste libellée « Lot ».
        label: lot.toLowerCase().startsWith('vendu') && !_lotWord.hasMatch(lot)
            ? 'Vente'
            : 'Lot',
        value: lot,
      ),
    if (date != null) date,
  ];
}

IdentificationLine? _dateLine(String type, String start, String end) {
  final String date;
  if (start.isEmpty || end.isEmpty || start == end) {
    date = start.isEmpty ? end : start;
  } else {
    date = 'du $start au $end';
  }
  final hasType = type.isNotEmpty && type != _notApplicable;
  if (date.isEmpty) {
    return hasType ? (label: 'Information', value: type) : null;
  }
  if (!hasType) return (label: 'Date', value: date);
  final label = _knownDateTypes[type];
  return label == null
      ? (label: 'Date', value: '$type : $date')
      : (label: label, value: date);
}

/// `AAAA-MM-JJ` devient `JJ/MM/AAAA` par réarrangement du texte (un DateTime
/// « corrigerait » une date impossible). Toute autre forme est conservée.
String _formatDate(String value) {
  final m = _isoDate.firstMatch(value);
  return m == null ? value : '${m[3]}/${m[2]}/${m[1]}';
}
