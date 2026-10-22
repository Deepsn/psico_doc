import '../../models/segmented_document.dart';
import '../../models/structured_data.dart';
import '../common/text_patterns.dart';
import 'psych_test_catalog.dart';

/// Stage 3 – extracts structured information with regular expressions:
/// dates, age, number of sessions and psychological test results.
class StructuredExtractor {
  StructuredExtractor({List<PsychTestInfo> testCatalog = psychTestCatalog})
    : _testPatterns = {
        for (final test in testCatalog)
          test: RegExp(
            '$wordStart(?:${test.aliases.map(RegExp.escape).join('|')})'
            '$wordEnd',
            unicode: true,
          ),
      };

  final Map<PsychTestInfo, RegExp> _testPatterns;

  static final _months =
      'janeiro fevereiro março abril maio junho julho agosto setembro '
              'outubro novembro dezembro'
          .split(' ');

  /// 14/03/2024 or 14/03/24
  static final _numericDate = RegExp(
    r'(?<!\d)(\d{1,2})/(\d{1,2})/(\d{4}|\d{2})(?!\d)',
  );

  /// 14 de março de 2024
  static final _writtenDate = RegExp(
    '(?<!\\d)(\\d{1,2})º? de (${_months.join('|')}) de (\\d{4})',
    caseSensitive: false,
  );

  static final _labeledAge = RegExp(
    r'idade\s*:?\s*(\d{1,3}\s+anos(?:\s+e\s+\d{1,2}\s+mes(?:es)?)?)',
    caseSensitive: false,
  );
  static final _ageInContext = RegExp(
    r'(?<!\d)(\d{1,3}\s+anos)(?=\s+de\s+idade)|\bcom\s+(\d{1,3}\s+anos)',
  );
  static final _sessionCount = RegExp(
    r'(?<!\d)(\d{1,3})\s+(?:sessões|sessão|encontros|atendimentos)',
    caseSensitive: false,
  );

  /// "percentil 25", "escore: 32", "QI total de 85", "18 pontos".
  static final _score = RegExp(
    r'(percentil|escore|pontuação|resultado|QI total|QI|score|nota)'
    r'\s*(?:total\s*)?(?:de|=|:)?\s*(\d+(?:[.,]\d+)?)'
    r'|(\d+(?:[.,]\d+)?)\s*(pontos)',
    caseSensitive: false,
    unicode: true,
  );

  /// Longer terms first, so "média inferior" wins over "média".
  static final _classification = anyTermPattern(
    splitTerms('''
      muito superior, médio superior, média superior, muito inferior,
      médio inferior, média inferior, abaixo da média, acima da média,
      dentro da média, superior, inferior, limítrofe, deficitário, deficitária,
      média, médio, mínimo, leve, moderado, moderada, grave, adequado, adequada
    '''),
  );

  StructuredData extract(SegmentedDocument document) {
    return StructuredData(
      sections: document.sections,
      dates: _extractDates(document),
      tests: _extractTests(document.sentences),
      age: _extractAge(document.text),
      sessionCount: _extractSessionCount(document.text),
    );
  }

  List<ExtractedDate> _extractDates(SegmentedDocument document) {
    final datesByRawText = <String, ExtractedDate>{};

    for (final sentence in document.sentences) {
      for (final match in _numericDate.allMatches(sentence)) {
        final date = _buildDate(
          day: int.parse(match[1]!),
          month: int.parse(match[2]!),
          year: _fourDigitYear(int.parse(match[3]!)),
        );
        if (date != null) {
          datesByRawText.putIfAbsent(
            match[0]!,
            () => ExtractedDate(raw: match[0]!, date: date, context: sentence),
          );
        }
      }
      for (final match in _writtenDate.allMatches(sentence)) {
        final date = _buildDate(
          day: int.parse(match[1]!),
          month: _months.indexOf(match[2]!.toLowerCase()) + 1,
          year: int.parse(match[3]!),
        );
        if (date != null) {
          datesByRawText.putIfAbsent(
            match[0]!,
            () => ExtractedDate(raw: match[0]!, date: date, context: sentence),
          );
        }
      }
    }

    return datesByRawText.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  /// Returns null for impossible dates such as 31/02/2024.
  DateTime? _buildDate({
    required int day,
    required int month,
    required int year,
  }) {
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final date = DateTime(year, month, day);
    return date.day == day ? date : null;
  }

  int _fourDigitYear(int year) {
    if (year >= 100) return year;
    final currentCentury = DateTime.now().year ~/ 100 * 100;
    final currentYearInCentury = DateTime.now().year % 100;
    return year <= currentYearInCentury
        ? currentCentury + year
        : currentCentury - 100 + year;
  }

  List<PsychTestResult> _extractTests(List<String> sentences) {
    final results = <PsychTestResult>[];

    for (final MapEntry(key: test, value: pattern) in _testPatterns.entries) {
      final mentions = [
        for (final sentence in sentences)
          if (pattern.firstMatch(sentence) case final match?)
            // Scores usually follow the test name, so look after the mention.
            (sentence: sentence, details: sentence.substring(match.start)),
      ];
      if (mentions.isEmpty) continue;

      // Prefer the mention that reports a score, then one with a classification.
      final best = mentions.firstWhere(
        (mention) => _score.hasMatch(mention.details),
        orElse: () => mentions.firstWhere(
          (mention) => _classification.hasMatch(mention.details),
          orElse: () => mentions.first,
        ),
      );

      results.add(
        PsychTestResult(
          name: test.name,
          fullName: test.fullName,
          context: best.sentence,
          score: _findScore(best.details),
          classification: _findClassification(best.details),
        ),
      );
    }
    return results;
  }

  String? _findScore(String text) {
    final match = _score.firstMatch(text);
    if (match == null) return null;
    return match[1] != null
        ? '${capitalize(match[1]!)} ${match[2]}'
        : '${match[3]} ${match[4]!.toLowerCase()}';
  }

  String? _findClassification(String text) {
    final match = _classification.firstMatch(text);
    return match == null ? null : capitalize(match[0]!.toLowerCase());
  }

  String? _extractAge(String text) {
    final labeled = _labeledAge.firstMatch(text);
    if (labeled != null) return labeled[1];

    final inContext = _ageInContext.firstMatch(text);
    return inContext == null ? null : (inContext[1] ?? inContext[2]);
  }

  int? _extractSessionCount(String text) {
    final counts = _sessionCount
        .allMatches(text)
        .map((match) => int.parse(match[1]!));
    return counts.isEmpty ? null : counts.reduce((a, b) => a > b ? a : b);
  }
}
