/// Normalise un code-barres : chiffres uniquement (espaces et tirets retirés),
/// zéros de tête supprimés. Retourne null si vide, non numérique (ex. URL d'un
/// QR code), ou de plus de 14 chiffres.
String? normalizeGtin(String raw) {
  final cleaned = raw.replaceAll(RegExp(r'[\s-]'), '');
  if (!RegExp(r'^\d{1,14}$').hasMatch(cleaned)) return null;
  final stripped = cleaned.replaceFirst(RegExp(r'^0+'), '');
  return stripped.isEmpty ? null : stripped;
}
