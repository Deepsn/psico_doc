/// Regular-expression helpers shared by the NLP stages.
///
/// Dart's `\b` only understands ASCII letters, so it fails around accented
/// Portuguese words ("José", "irmã"). The fragments below use Unicode
/// properties instead; patterns that include them must be created with
/// `unicode: true`.
library;

/// Matches a position not preceded by a letter or digit.
const wordStart = r'(?<![\p{L}\p{N}])';

/// Matches a position not followed by a letter or digit.
const wordEnd = r'(?![\p{L}\p{N}])';

/// A capitalized word: "Maria", "SOUZA", "Ângela".
const capitalizedWord = r'\p{Lu}\p{L}+';

/// Particles found inside Portuguese names: "da", "dos", "DE"...
const nameParticle = r'(?:d[aeo]s?|D[AEO]S?)';

/// Capitalized words on the same line, optionally joined by particles,
/// e.g. "Maria Clara da Silva".
const properNounSequence =
    '$capitalizedWord(?:[ \\t]+(?:$nameParticle[ \\t]+)?$capitalizedWord)*';

/// "ansiedade, ansios*,\n nervosismo" → ["ansiedade", "ansios*", "nervosismo"].
List<String> splitTerms(String commaSeparatedTerms) => commaSeparatedTerms
    .split(',')
    .map((term) => term.trim())
    .where((term) => term.isNotEmpty)
    .toList();

/// Builds a pattern matching any of [terms] as whole words.
///
/// Terms ending in `*` are stems: `ansios*` matches "ansiosa", "ansiosos"...
/// Matching is case-insensitive.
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

/// Matches placeholders inserted by the anonymizer, e.g. `[NOME_1]`.
final placeholderPattern = RegExp(r'\[[A-Z_]+(?:_\d+)?\]');

/// Splits text into lower-case words, ignoring placeholders and numbers.
List<String> tokenize(String text) {
  final withoutPlaceholders = text.replaceAll(placeholderPattern, ' ');
  return RegExp(r'\p{L}+', unicode: true)
      .allMatches(withoutPlaceholders.toLowerCase())
      .map((match) => match[0]!)
      .toList();
}

/// "média inferior" → "Média inferior".
String capitalize(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
