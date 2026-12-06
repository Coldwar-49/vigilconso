import 'dart:io';

class StyleViolation {
  StyleViolation(this.file, this.line, this.rule, this.snippet);
  final String file;
  final int line;
  final String rule;
  final String snippet;
  @override
  String toString() => '$file:$line [$rule] $snippet';
}

/// Styles codés en dur interdits dans les écrans et widgets (D-06).
final Map<String, RegExp> styleRules = {
  'fontSize littéral': RegExp(r'fontSize:\s*\d'),
  'couleur hexadécimale en dur': RegExp(r'Color\(\s*0x[0-9A-Fa-f]+\s*\)'),
  'couleur Material en dur':
      RegExp(r'(?<![A-Za-z_])Colors\.(?!transparent\b|white|black)[a-z]\w*'),
  // Ouverture seulement : les arguments sont extraits par _balancedArgs (parenthèses équilibrées,
  // robuste aux appels imbriqués comme MediaQuery.of(context).padding.bottom + 8).
  'espacement littéral (EdgeInsets)':
      RegExp(r'EdgeInsets\.(all|symmetric|only|fromLTRB)\('),
  // spacing / runSpacing littéraux (Wrap, Row, Column) ; la lookbehind exclut letterSpacing / wordSpacing.
  'espacement littéral (spacing)':
      RegExp(r'(?<![A-Za-z_])(spacing|runSpacing):\s*[1-9]\d*(\.\d+)?'),
  'espacement littéral (SizedBox)':
      RegExp(r'SizedBox\(\s*(height|width):\s*[1-9]\d*(\.\d+)?\s*\)'),
  'rayon littéral': RegExp(r'Radius\.circular\(\s*[1-9]'),
};

/// Composants bruts à remplacer par les composants partagés (DSGN-04).
final Map<String, RegExp> componentRules = {
  'Card brut (utiliser AppCard)': RegExp(r'(?<![A-Za-z_])Card\('),
  'bouton brut (utiliser AppButton)': RegExp(
      r'(?<![A-Za-z_])(ElevatedButton|FilledButton|OutlinedButton)(\.icon)?\('),
  'puce brute (utiliser AppChip)':
      RegExp(r'(?<![A-Za-z_])(Filter|Action|Choice|Input)?Chip\('),
};

final Map<String, RegExp> allRules = {...styleRules, ...componentRules};

/// Retire les commentaires `//` (ligne par ligne) en conservant la numérotation.
String _stripComments(String src) => src.split('\n').map((l) {
      final i = l.indexOf('//');
      return i < 0 ? l : l.substring(0, i);
    }).join('\n');

/// Règles dont la regex ne capture que l'ouverture `(` : les arguments sont extraits
/// avec parenthèses équilibrées puis testés avec [_literalNumber].
const Set<String> _balancedRules = {'espacement littéral (EdgeInsets)'};
final RegExp _literalNumber = RegExp(r'(?<![\w.])[1-9]\d*(\.\d+)?');

/// Texte entre la parenthèse ouvrante d'index [open] et sa fermante correspondante
/// (profondeur comptée, multiligne). Si non fermée : jusqu'à la fin du texte.
String _balancedArgs(String text, int open) {
  var depth = 0;
  for (var i = open; i < text.length; i++) {
    final c = text[i];
    if (c == '(') depth++;
    if (c == ')' && --depth == 0) return text.substring(open + 1, i);
  }
  return text.substring(open + 1);
}

List<StyleViolation> scanSource(String file, String source,
    {Map<String, RegExp>? rules}) {
  final text = _stripComments(source);
  final out = <StyleViolation>[];
  (rules ?? styleRules).forEach((name, re) {
    for (final m in re.allMatches(text)) {
      var snippet = m.group(0)!;
      if (_balancedRules.contains(name)) {
        final args = _balancedArgs(text, m.end - 1); // m.end - 1 = index de '('
        if (!_literalNumber.hasMatch(args)) continue;
        snippet = '$snippet$args)';
      }
      final line = '\n'.allMatches(text.substring(0, m.start)).length + 1;
      out.add(StyleViolation(file, line, name, snippet.replaceAll('\n', ' ')));
    }
  });
  return out;
}

List<StyleViolation> scanFiles(Iterable<String> paths,
        {Map<String, RegExp>? rules}) =>
    [
      for (final p in paths)
        ...scanSource(p, File(p).readAsStringSync(), rules: rules)
    ];

List<String> dartFilesIn(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .map((f) => f.path.replaceAll('\\', '/'))
    .where((p) => p.endsWith('.dart'))
    .toList()
  ..sort();
