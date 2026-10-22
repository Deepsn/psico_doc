import '../../models/segmented_document.dart';
import '../common/text_patterns.dart';

/// Splits a report into sections (by its headings) and sentences.
///
/// Headings follow the structure recommended for psychological documents
/// (Identificação, Descrição da demanda, Procedimento, Análise, Conclusão),
/// plus a few common in clinical records.
class DocumentSegmenter {
  const DocumentSegmenter();

  static const _untitledSection = 'Cabeçalho';

  static const _knownHeadings = [
    'identificação',
    'descrição da demanda',
    'demanda',
    'motivo do encaminhamento',
    'queixa principal',
    'procedimentos',
    'procedimento',
    'instrumentos utilizados',
    'histórico',
    'anamnese',
    'análise',
    'resultados',
    'evolução',
    'observações',
    'hipótese diagnóstica',
    'conclusão',
    'encaminhamentos',
    'recomendações',
    'referências',
  ];

  /// "2. Conclusão", "III - Análise:", "Conclusão: texto na mesma linha".
  /// A sentence such as "Análise do desempenho..." is not a heading.
  static final _knownHeadingLine = RegExp(
    r'^(?:\d+[.)-]?\s*|[IVX]+\s*[.)-]\s*)?'
    '(${_knownHeadings.join('|')})'
    r'\s*(?:[:\-–]\s*(.*))?$',
    caseSensitive: false,
    unicode: true,
  );

  /// Session notes in clinical records: "Sessão de 10/01/2024".
  static final _sessionHeadingLine = RegExp(
    '^(?:sessão|atendimento|consulta|evolução)$wordEnd'
    r'[^.:]{0,20}\d{1,2}/\d{1,2}/\d{2,4}\s*:?$',
    caseSensitive: false,
    unicode: true,
  );

  /// Short lines written entirely in upper case, e.g. "AVALIAÇÃO COGNITIVA".
  static final _upperCaseHeadingLine = RegExp(
    r'^(?:\d+[.)-]?\s*)?[\p{Lu}][\p{Lu}\s/–-]{3,59}$',
    unicode: true,
  );

  /// Abbreviations whose period does not end a sentence.
  static final _abbreviations =
      'dr dra sr sra srta prof profa n nº no p pág aprox ex obs tel av r cf'
          .split(' ')
          .toSet();

  static final _sentenceEnding = RegExp(r'[.!?…]+["\)]?\s+');
  static final _sentenceStart = RegExp(r'[\p{Lu}\d\[("]', unicode: true);

  SegmentedDocument segment(String text) {
    final sections = splitSections(text);
    return SegmentedDocument(
      text: text,
      sections: sections,
      // Sentences come from section bodies, so headings are not sentences.
      sentences: [
        for (final section in sections) ...splitSentences(section.content),
      ],
    );
  }

  List<DocumentSection> splitSections(String text) {
    final sections = <DocumentSection>[];
    var title = _untitledSection;
    var content = <String>[];

    void closeSection() {
      final body = content.join('\n').trim();
      if (body.isNotEmpty) {
        sections.add(DocumentSection(title: title, content: body));
      }
      content = [];
    }

    for (final line in text.split('\n')) {
      final heading = _parseHeading(line);
      if (heading == null) {
        content.add(line);
        continue;
      }
      closeSection();
      title = heading.title;
      content.add(heading.inlineContent);
    }
    closeSection();
    return sections;
  }

  /// Returns the title of a heading line (plus any text written after it on
  /// the same line), or null when [line] is not a heading.
  ({String title, String inlineContent})? _parseHeading(String line) {
    if (_knownHeadingLine.firstMatch(line) case final match?) {
      return (
        title: capitalize(match[1]!.toLowerCase()),
        inlineContent: match[2] ?? '',
      );
    }
    if (_sessionHeadingLine.hasMatch(line)) {
      return (title: line.replaceAll(RegExp(r'\s*:$'), ''), inlineContent: '');
    }
    if (_upperCaseHeadingLine.hasMatch(line)) {
      return (title: capitalize(line.toLowerCase()), inlineContent: '');
    }
    return null;
  }

  List<String> splitSentences(String text) {
    return text
        .split(RegExp(r'\n+'))
        .expand(_splitParagraph)
        .where((sentence) => sentence.isNotEmpty)
        .toList();
  }

  List<String> _splitParagraph(String paragraph) {
    final sentences = <String>[];
    var start = 0;

    for (final ending in _sentenceEnding.allMatches(paragraph)) {
      if (ending.end >= paragraph.length) break;
      final candidate = paragraph.substring(start, ending.end).trim();
      final nextChar = paragraph[ending.end];
      if (_endsWithAbbreviation(candidate) ||
          !_sentenceStart.hasMatch(nextChar)) {
        continue;
      }
      sentences.add(candidate);
      start = ending.end;
    }

    sentences.add(paragraph.substring(start).trim());
    return sentences;
  }

  bool _endsWithAbbreviation(String sentence) {
    final words = sentence.split(' ');
    final lastWord = words.last.replaceAll(RegExp(r'[.!?…"\)]+$'), '');
    return _abbreviations.contains(lastWord.toLowerCase());
  }
}
