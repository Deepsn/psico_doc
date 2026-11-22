import 'package:flutter_test/flutter_test.dart';
import 'package:psico_sintese/data/default_templates.dart';
import 'package:psico_sintese/data/sample_reports.dart';
import 'package:psico_sintese/models/analyzed_report.dart';
import 'package:psico_sintese/nlp/analysis_pipeline.dart';
import 'package:psico_sintese/nlp/export/language_model_field_mapper.dart';
import 'package:psico_sintese/nlp/export/report_document_builder.dart';
import 'package:psico_sintese/nlp/semantic/text_generator.dart';
import 'package:psico_sintese/services/document_text_reader.dart';
import 'package:psico_sintese/services/report_document_writer.dart';

class _FakeGenerator implements TextGenerator {
  _FakeGenerator(this.reply);

  final String reply;

  @override
  Future<String> generate({
    required String systemInstruction,
    required String prompt,
  }) async {
    if (reply.isEmpty) throw StateError('sem conexão');
    return reply;
  }
}

void main() {
  final laudoTemplate = defaultTemplates.first;

  Future<AnalyzedReport> analyze(String text) =>
      AnalysisPipeline().run(title: 'Caso 12', rawText: text);

  test('fills a template from the "Rótulo: valor" lines of a form', () async {
    final report = await analyze('''
Nome: Maria Souza
Finalidade: Avaliar dificuldades de atenção na escola.
Solicitante: Escola
Número de sessões: 4 a 8
Instrumentos utilizados: Entrevista, Escalas
Análise: Paciente apresenta desatenção.
Os sintomas aparecem em casa e na escola.
Conclusão: Indica-se acompanhamento psicológico.''');

    final result = await ReportTemplateFiller().fill(report, laudoTemplate);
    final values = result.values;

    expect(result.usedLanguageModel, isFalse);
    expect(values['patient-name'], isNot(contains('Maria')));
    expect(values['purpose'], 'Avaliar dificuldades de atenção na escola.');
    expect(values['requester'], 'Escola');
    expect(values['sessions'], '4 a 8');
    expect(values['instruments'], 'Entrevista, Escalas');
    expect(values['analysis'], contains('em casa e na escola'));
    expect(values['conclusion'], 'Indica-se acompanhamento psicológico.');
  });

  test('infers fields from a free-text report', () async {
    final report = await analyze(sampleReports.first.text);

    final values = (await ReportTemplateFiller().fill(
      report,
      laudoTemplate,
    )).values;

    expect(values['patient-name'], '[NOME_1]');
    expect(values['purpose'], contains('esquecimento'));
    expect(values['sessions'], '4 a 8');
    expect(values['instruments'], 'Entrevista, Testes psicológicos');
    expect(values['analysis'], contains('NEUPSILIN'));
    expect(values['conclusion'], startsWith('Os resultados indicam'));
  });

  test('prefers the language model answers and keeps valid options', () async {
    final report = await analyze(sampleReports.first.text);
    final filler = ReportTemplateFiller(
      languageModelMapper: LanguageModelFieldMapper(
        _FakeGenerator('''
```json
{"campos": {
  "purpose": "Investigar queixas de ansiedade.",
  "requester": "Vizinho",
  "instruments": ["Entrevista", "Inventado"],
  "conclusion": ""
}}
```'''),
      ),
    );

    final result = await filler.fill(report, laudoTemplate);

    expect(result.usedLanguageModel, isTrue);
    expect(result.values['purpose'], 'Investigar queixas de ansiedade.');
    expect(result.values['requester'], isNot('Vizinho'));
    expect(result.values['instruments'], contains('Entrevista'));
    expect(result.values['instruments'], isNot(contains('Inventado')));
    expect(result.values['conclusion'], isNotEmpty);
  });

  test('falls back to local mapping when the model fails', () async {
    final report = await analyze(sampleReports.first.text);
    final filler = ReportTemplateFiller(
      languageModelMapper: LanguageModelFieldMapper(_FakeGenerator('')),
    );

    final result = await filler.fill(report, laudoTemplate);

    expect(result.usedLanguageModel, isFalse);
    expect(result.notice, contains('sem conexão'));
    expect(result.values['conclusion'], isNotEmpty);
  });

  group('writes documents', () {
    late AnalyzedReport report;
    const builder = ReportDocumentBuilder();
    const writer = ReportDocumentWriter();
    const reader = DocumentTextReader();

    setUpAll(() async => report = await analyze(sampleReports.first.text));

    for (final format in ReportExportFormat.values) {
      test('as ${format.label}', () async {
        final document = builder.fromTemplate(laudoTemplate, {
          'purpose': 'Avaliação de atenção – queixa escolar ≥ 6 meses',
          'analysis': 'Primeiro parágrafo.\n\nSegundo parágrafo.',
        }, title: 'Laudo psicológico');

        final bytes = await writer.write(document, format);
        final text = reader.read(
          fileName: writer.fileName(document.title, format),
          bytes: bytes,
        );

        expect(text.toLowerCase(), contains('laudo psicológico'));
        expect(text, contains('Avaliação de atenção'));
        expect(text, contains('Segundo parágrafo.'));
        expect(text.toLowerCase(), contains('conclusão'));
      });
    }

    test('the analysis summary as PDF', () async {
      final document = builder.fromAnalysis(
        report,
        title: report.title,
        includeAnonymizedText: true,
      );

      final bytes = await writer.write(document, ReportExportFormat.pdf);
      final text = reader.read(fileName: 'a.pdf', bytes: bytes);

      expect(text, contains('Resumo'));
      expect(text, contains('Texto anonimizado'));
    });
  });

  test('builds a safe file name from the title', () {
    expect(
      const ReportDocumentWriter().fileName(
        'Laudo: caso 12/2024',
        ReportExportFormat.docx,
      ),
      'Laudo caso 12 2024.docx',
    );
  });
}
