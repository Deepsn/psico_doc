import '../../models/analyzed_report.dart';
import '../../models/report_document.dart';
import '../../models/report_template.dart';
import '../../models/structured_data.dart';
import '../../ui/formatters.dart';
import 'report_field_mapper.dart';

class TemplateFillResult {
  const TemplateFillResult({
    required this.values,
    required this.usedLanguageModel,
    this.notice,
  });

  final TemplateFieldValues values;
  final bool usedLanguageModel;
  final String? notice;
}

class ReportTemplateFiller {
  ReportTemplateFiller({
    this._languageModelMapper,
    this._fallbackMapper = const LocalReportFieldMapper(),
  });

  final ReportFieldMapper? _languageModelMapper;
  final ReportFieldMapper _fallbackMapper;

  Future<TemplateFillResult> fill(
    AnalyzedReport report,
    ReportTemplate template,
  ) async {
    final localValues = await _fallbackMapper.map(report, template);

    final languageModel = _languageModelMapper;
    if (languageModel == null) {
      return TemplateFillResult(values: localValues, usedLanguageModel: false);
    }
    try {
      final modelValues = await languageModel.map(report, template);
      return TemplateFillResult(
        values: {
          for (final field in template.fields)
            field.id: (modelValues[field.id] ?? '').isNotEmpty
                ? modelValues[field.id]!
                : localValues[field.id] ?? '',
        },
        usedLanguageModel: true,
      );
    } catch (error) {
      return TemplateFillResult(
        values: localValues,
        usedLanguageModel: false,
        notice:
            'A IA não pôde preencher o modelo ($error). Os campos foram '
            'preenchidos a partir da estrutura do laudo.',
      );
    }
  }
}

class ReportDocumentBuilder {
  const ReportDocumentBuilder();

  ReportDocument fromAnalysis(
    AnalyzedReport report, {
    required String title,
    bool includeAnonymizedText = false,
    DateTime? generatedAt,
  }) {
    final analysis = report.semanticAnalysis;
    final data = report.structuredData;
    final period = formatPeriod(data.dates.map((date) => date.date));

    return ReportDocument(
      title: title,
      sections: [
        ReportDocumentSection(
          fields: [
            ReportDocumentField(
              label: 'Analisado em',
              value: formatDateTime(report.createdAt),
            ),
            if (data.age case final age?)
              ReportDocumentField(label: 'Idade', value: age),
            if (data.sessionCount case final sessions?)
              ReportDocumentField(label: 'Sessões', value: '$sessions'),
            if (period != null)
              ReportDocumentField(label: 'Período', value: period),
            ReportDocumentField(
              label: 'Análise',
              value: [analysis.engine.label, ?analysis.modelName].join(' – '),
            ),
          ],
        ),
        ReportDocumentSection(
          title: 'Resumo',
          paragraphs: _paragraphs(analysis.summary),
        ),
        if (analysis.keyPoints.isNotEmpty)
          ReportDocumentSection(
            title: 'Pontos-chave',
            items: analysis.keyPoints,
          ),
        if (analysis.symptoms.isNotEmpty)
          ReportDocumentSection(
            title: 'Sintomas e queixas',
            items: analysis.symptoms,
          ),
        if (analysis.themes.isNotEmpty)
          ReportDocumentSection(
            title: 'Temas relevantes',
            items: analysis.themes,
          ),
        if (data.tests.isNotEmpty)
          ReportDocumentSection(
            title: 'Testes aplicados',
            items: data.tests.map(_describeTest).toList(),
          ),
        if (includeAnonymizedText)
          ReportDocumentSection(
            title: 'Texto anonimizado',
            paragraphs: _paragraphs(report.anonymizedText),
          ),
      ],
      footer: _footer(generatedAt ?? DateTime.now()),
    );
  }

  ReportDocument fromTemplate(
    ReportTemplate template,
    TemplateFieldValues values, {
    required String title,
    DateTime? generatedAt,
  }) {
    final sections = <ReportDocumentSection>[];
    var pendingFields = <ReportDocumentField>[];

    void flushFields() {
      if (pendingFields.isEmpty) return;
      sections.add(ReportDocumentSection(fields: pendingFields));
      pendingFields = [];
    }

    for (final field in template.fields) {
      final value = values[field.id]?.trim() ?? '';
      if (field.type == ReportFieldType.multiline) {
        flushFields();
        sections.add(
          ReportDocumentSection(
            title: field.label,
            paragraphs: _paragraphs(value),
          ),
        );
      } else {
        pendingFields.add(
          ReportDocumentField(label: field.label, value: value),
        );
      }
    }
    flushFields();

    return ReportDocument(
      title: title,
      sections: sections,
      footer: _footer(generatedAt ?? DateTime.now()),
    );
  }

  List<String> _paragraphs(String text) => text
      .split(RegExp(r'\n\s*\n'))
      .map((paragraph) => paragraph.trim())
      .where((paragraph) => paragraph.isNotEmpty)
      .toList();

  String _describeTest(PsychTestResult test) {
    final details = [?test.score, ?test.classification].join(' – ');
    final name = test.fullName == test.name
        ? test.name
        : '${test.fullName} (${test.name})';
    return details.isEmpty ? name : '$name: $details';
  }

  String _footer(DateTime generatedAt) =>
      'Documento gerado pelo PsicoSíntese em ${formatDate(generatedAt)}. '
      'Dados pessoais foram substituídos por marcadores. Ferramenta de apoio: '
      'revise o conteúdo antes de qualquer uso clínico.';
}
