import '../../models/analyzed_report.dart';
import '../../models/anonymization.dart';
import '../../models/report_template.dart';
import '../../models/segmented_document.dart';
import '../../models/structured_data.dart';
import '../../ui/formatters.dart';
import '../common/portuguese_stopwords.dart';
import '../common/text_patterns.dart';

typedef TemplateFieldValues = Map<String, String>;

abstract interface class ReportFieldMapper {
  Future<TemplateFieldValues> map(
    AnalyzedReport report,
    ReportTemplate template,
  );
}

bool fieldHasOptions(ReportTemplateField field) =>
    field.type == ReportFieldType.dropdown ||
    field.type == ReportFieldType.singleChoice ||
    field.type == ReportFieldType.multiChoice;

List<String> selectedOptions(ReportTemplateField field, String value) {
  final folded = foldAccents(value);
  return [
    for (final option in field.options)
      if (folded.contains(foldAccents(option))) option,
  ];
}

String fitValueToField(ReportTemplateField field, String value) {
  final clean = value.trim();
  if (!fieldHasOptions(field) || clean.isEmpty) return clean;

  final folded = foldAccents(clean);
  for (final option in field.options) {
    if (foldAccents(option) == folded) return option;
  }
  final matches = selectedOptions(field, clean);
  if (field.type == ReportFieldType.multiChoice) return matches.join(', ');
  return matches.isEmpty ? '' : matches.first;
}

class LocalReportFieldMapper implements ReportFieldMapper {
  const LocalReportFieldMapper();

  /// Groups words that name the same part of a laudo, so a "Queixa trazida"
  /// field finds a "Demanda" section. Words are compared by their first six
  /// letters, which absorbs plural and gender ("resultado"/"resultados").
  static const _synonymGroups = [
    ['demanda', 'queixa', 'motivo', 'finalidade'],
    ['anamnese', 'historico', 'historia'],
    ['procedimento', 'instrumentos', 'metodologia'],
    ['analise', 'resultados', 'discussao'],
    ['conclusao', 'sintese', 'parecer', 'consideracoes'],
    ['encaminhamentos', 'recomendacoes', 'orientacoes', 'sugestoes'],
    ['intervencoes', 'conduta'],
  ];

  static const _stemLength = 6;

  static const _minSectionSimilarity = 0.5;

  @override
  Future<TemplateFieldValues> map(
    AnalyzedReport report,
    ReportTemplate template,
  ) async {
    final labeled = _labeledValues(report.anonymizedText, template);
    return {
      for (final field in template.fields)
        field.id: fitValueToField(
          field,
          labeled[field.id] ?? _inferValue(report, field) ?? '',
        ),
    };
  }

  /// Reports written from a form keep each answer as "Rótulo: valor", with
  /// long answers continuing on the next lines until the next label.
  Map<String, String> _labeledValues(String text, ReportTemplate template) {
    final labelPatterns = {
      for (final field in template.fields)
        field.id: RegExp(
          // "Data da sessão :" casa com o rótulo "Data da sessão".
          '^\\s*${RegExp.escape(foldAccents(field.label))}\\s*:',
        ),
    };
    final lines = text.split('\n');
    final foldedLines = lines.map(foldAccents).toList();

    String? fieldAt(int index) {
      for (final MapEntry(key: id, value: pattern) in labelPatterns.entries) {
        if (pattern.hasMatch(foldedLines[index])) return id;
      }
      return null;
    }

    final values = <String, String>{};
    for (var index = 0; index < lines.length; index++) {
      final id = fieldAt(index);
      if (id == null || values.containsKey(id)) continue;
      final field = template.fields.firstWhere((field) => field.id == id);

      final firstLine = lines[index];
      final value = [firstLine.substring(firstLine.indexOf(':') + 1).trim()];
      if (field.type == ReportFieldType.multiline) {
        while (index + 1 < lines.length && fieldAt(index + 1) == null) {
          value.add(lines[++index]);
        }
      }
      final joined = value.join('\n').trim();
      if (joined.isNotEmpty) values[id] = joined;
    }
    return values;
  }

  String? _inferValue(AnalyzedReport report, ReportTemplateField field) {
    final label = foldAccents(field.label);
    final data = report.structuredData;
    final analysis = report.semanticAnalysis;
    final words = _keywords(label).toList();
    bool mentions(List<String> stems) =>
        words.any((word) => stems.any(word.startsWith));

    if (field.type == ReportFieldType.date) return _dateFor(label, data.dates);
    if (mentions(['idade'])) return data.age;
    if (mentions(['sess']) && data.sessionCount != null) {
      return _sessionCountFor(field, data.sessionCount!);
    }
    if (mentions(['nome', 'paciente'])) {
      return _firstPlaceholder(report, SensitiveDataType.personName);
    }

    if (fieldHasOptions(field)) return _optionsFor(field, report);

    if (_matchingSection(label, data.sections) case final section?) {
      return section.content;
    }

    if (mentions(['instrument', 'teste'])) {
      return data.tests.map((test) => test.name).join(', ');
    }
    if (mentions(['resultado']) && data.tests.isNotEmpty) {
      return data.tests.map(_describeTest).join('\n');
    }
    if (mentions(['queixa', 'demanda'])) {
      return analysis.symptoms.join(', ');
    }
    if (mentions(['analise'])) {
      return analysis.keyPoints.isEmpty
          ? analysis.summary
          : analysis.keyPoints.map((point) => '- $point').join('\n');
    }
    if (mentions(['conclus', 'sintese', 'parecer', 'resumo'])) {
      return analysis.summary;
    }
    return null;
  }

  String? _dateFor(String label, List<ExtractedDate> dates) {
    if (dates.isEmpty) return null;
    final keywords = _keywords(label).where((word) => word != 'data');
    for (final date in dates) {
      final context = foldAccents(date.context);
      if (keywords.any(context.contains)) return formatDate(date.date);
    }
    if (label.contains('nascimento')) return null;
    final latest = dates
        .map((date) => date.date)
        .reduce((latest, date) => date.isAfter(latest) ? date : latest);
    return formatDate(latest);
  }

  String _sessionCountFor(ReportTemplateField field, int count) {
    if (!fieldHasOptions(field)) return '$count';
    for (final option in field.options) {
      final numbers = RegExp(
        r'\d+',
      ).allMatches(option).map((match) => int.parse(match[0]!)).toList();
      if (numbers.isEmpty) continue;
      final opensUpward = foldAccents(option).contains('mais');
      final min = numbers.first;
      final max = opensUpward ? count : numbers.last;
      if (count >= min && count <= max) return option;
    }
    return '';
  }

  String? _firstPlaceholder(AnalyzedReport report, SensitiveDataType type) {
    for (final entity in report.anonymization.entities) {
      if (entity.type == type) return entity.placeholder;
    }
    return null;
  }

  String _optionsFor(ReportTemplateField field, AnalyzedReport report) {
    final text = foldAccents(report.anonymizedText);
    final tests = report.structuredData.tests;
    final matches = [
      for (final option in field.options)
        if (text.contains(foldAccents(option)) ||
            (foldAccents(option).contains('teste') && tests.isNotEmpty))
          option,
    ];
    return matches.join(', ');
  }

  DocumentSection? _matchingSection(
    String label,
    List<DocumentSection> sections,
  ) {
    final labelStems = _stems(label);
    if (labelStems.isEmpty) return null;

    DocumentSection? best;
    var bestSimilarity = 0.0;
    for (final section in sections) {
      if (section.content.trim().isEmpty) continue;
      final titleStems = _stems(foldAccents(section.title));
      final shared = labelStems.intersection(titleStems).length;
      final similarity = shared / labelStems.union(titleStems).length;
      if (similarity > bestSimilarity) {
        best = section;
        bestSimilarity = similarity;
      }
    }
    return bestSimilarity >= _minSectionSimilarity ? best : null;
  }

  Set<String> _stems(String foldedText) => {
    for (final word in _keywords(foldedText)) _canonicalStem(word),
  };

  String _canonicalStem(String word) {
    final stem = _stemOf(word);
    for (final group in _synonymGroups) {
      if (group.any((synonym) => _stemOf(synonym) == stem)) {
        return _stemOf(group.first);
      }
    }
    return stem;
  }

  String _stemOf(String word) =>
      word.length > _stemLength ? word.substring(0, _stemLength) : word;

  Iterable<String> _keywords(String foldedText) => foldedText
      .split(RegExp(r'[^a-z0-9]+'))
      .where((word) => word.length >= 4 && !portugueseStopwords.contains(word));

  String _describeTest(PsychTestResult test) {
    final details = [?test.score, ?test.classification].join(' – ');
    return details.isEmpty ? test.fullName : '${test.fullName}: $details';
  }
}
