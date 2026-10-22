import 'package:flutter_test/flutter_test.dart';
import 'package:psico_sintese/data/sample_reports.dart';
import 'package:psico_sintese/models/segmented_document.dart';
import 'package:psico_sintese/models/semantic_analysis.dart';
import 'package:psico_sintese/nlp/analysis_pipeline.dart';
import 'package:psico_sintese/nlp/semantic/semantic_analyzer.dart';

/// Stands in for Gemma; records what it received.
class FakeLanguageModel implements SemanticAnalyzer {
  FakeLanguageModel({this.fails = false});

  final bool fails;
  String? receivedText;

  @override
  Future<SemanticAnalysis> analyze(SegmentedDocument document) async {
    receivedText = document.text;
    if (fails) throw Exception('servidor indisponível');
    return const SemanticAnalysis(
      summary: 'Resumo gerado pelo modelo.',
      keyPoints: [],
      symptoms: ['Ansiedade'],
      themes: [],
      engine: AnalysisEngine.gemma,
      modelName: 'gemma3:4b',
    );
  }
}

void main() {
  final sample = sampleReports.first;

  test('runs every stage in order', () async {
    final stages = <PipelineStage>[];

    await AnalysisPipeline().run(
      title: sample.title,
      rawText: sample.text,
      onStageStarted: stages.add,
    );

    expect(stages, PipelineStage.values);
  });

  test('sends only anonymized text to the language model', () async {
    final languageModel = FakeLanguageModel();

    final report = await AnalysisPipeline(
      languageModelAnalyzer: languageModel,
    ).run(title: 'Laudo de Mariana', rawText: sample.text);

    expect(languageModel.receivedText, isNot(contains('Mariana')));
    expect(languageModel.receivedText, contains('[NOME_1]'));
    expect(report.title, 'Laudo de [NOME_1]');
    expect(report.semanticAnalysis.engine, AnalysisEngine.gemma);
  });

  test('falls back to local analysis when the model fails', () async {
    final report = await AnalysisPipeline(
      languageModelAnalyzer: FakeLanguageModel(fails: true),
    ).run(title: sample.title, rawText: sample.text);

    expect(report.semanticAnalysis.engine, AnalysisEngine.local);
    expect(report.semanticAnalysis.notice, contains('servidor indisponível'));
    expect(report.semanticAnalysis.summary, isNotEmpty);
    expect(report.structuredData.tests, isNotEmpty);
  });
}
