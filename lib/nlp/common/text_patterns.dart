/// Dart's `\b` only understands ASCII letters, so it fails around accented
/// Portuguese words ("José", "irmã"). The fragments below use Unicode
/// properties instead; patterns that include them must be created with
/// `unicode: true`.
library;

const wordStart = r'(?<![\p{L}\p{N}])';

const wordEnd = r'(?![\p{L}\p{N}])';

const capitalizedWord = r'\p{Lu}\p{L}+';

const nameParticle = r'(?:d[aeo]s?|D[AEO]S?)';

const properNounSequence =
    '$capitalizedWord(?:[ \\t]+(?:$nameParticle[ \\t]+)?$capitalizedWord)*';

/// "ansiedade, ansios*,\n nervosismo" → ["ansiedade", "ansios*", "nervosismo"].
List<String> splitTerms(String commaSeparatedTerms) => commaSeparatedTerms
    .split(',')
    .map((term) => term.trim())
    .where((term) => term.isNotEmpty)
    .toList();

RegExp anyTermPattern(Iterable<String> terms) {
  final alternatives = terms.map((term) {
    if (term.endsWith('*')) {
      return '${RegExp.escape(term.substring(0, term.length - 1))}\\p{L}*';
    }
    return RegExp.escape(term);
  });
  return RegExp(
    '$wordStart(?:${alternatives.join('|')})$wordEnd',
    caseSensitive: false,
    unicode: true,
  );
}

final placeholderPattern = RegExp(r'\[[A-Z_]+(?:_\d+)?\]');

List<String> tokenize(String text) {
  final withoutPlaceholders = text.replaceAll(placeholderPattern, ' ');
  return RegExp(r'\p{L}+', unicode: true)
      .allMatches(withoutPlaceholders.toLowerCase())
      .map((match) => match[0]!)
      .toList();
}

String capitalize(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

const _accentFolding = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
  'é': 'e', 'ê': 'e', 'è': 'e', 'í': 'i', 'î': 'i', //
  'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ú': 'u', //
  'ü': 'u', 'ç': 'c',
};

String foldAccents(String text) => text
    .toLowerCase()
    .split('')
    .map((char) => _accentFolding[char] ?? char)
    .join();
