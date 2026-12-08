// Lecture des champs texte à valeurs multiples de RappelConso (Dart pur).

/// Sépare sur « | » SEULEMENT (D-03) : les virgules font partie des phrases.
/// Accepte une String ou une List ; null et autres types donnent [].
/// Chaque partie est rognée, les parties vides sont retirées.
List<String> splitRappelValues(dynamic raw) {
  final Iterable<String> parts = switch (raw) {
    String s => s.split('|'),
    List l => l.whereType<String>(),
    _ => const <String>[],
  };
  return parts.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
}

/// Texte partagé d'un rappel : tous les risques, sans troncature.
String buildShareText(Map<dynamic, dynamic> rappel) {
  final title = rappel['libelle'] ?? 'Produit rappelé';
  final brand =
      (rappel['marque_produit'] ?? rappel['nom_marque'])?.toString() ?? '';
  final risks = splitRappelValues(rappel['risques_encourus']).join(' · ');
  final url = rappel['lien_vers_la_fiche_rappel']?.toString() ?? '';

  final buffer = StringBuffer()..writeln('🚨 Rappel produit : $title');
  if (brand.isNotEmpty) buffer.writeln('Marque : $brand');
  if (risks.isNotEmpty) buffer.writeln('Risque : $risks');
  if (url.isNotEmpty) buffer.writeln('\nFiche officielle :\n$url');
  buffer.writeln('\nVia VigilConso');
  return buffer.toString();
}
