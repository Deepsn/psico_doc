import '../models/analyzed_report.dart';
import '../models/patient.dart';
import '../models/segmented_document.dart';
import '../models/semantic_analysis.dart';
import 'anonymization/anonymizer.dart';
import 'extraction/structured_extractor.dart';
import 'preprocessing/document_segmenter.dart';
import 'preprocessing/text_preprocessor.dart';
import 'semantic/local_semantic_analyzer.dart';
import 'semantic/semantic_analyzer.dart';

enum PipelineStage {
  preprocessing('Pré-processamento', 'Normalização e limpeza do texto'),
  anonymization('Anonimização', 'NER + RegEx para remover dados pessoais'),
  structuring('Extração estruturada', 'Seções, datas e testes psicológicos'),
  semanticAnalysis('Análise e sumarização', 'Resumo, sintomas e temas');

  const PipelineStage(this.title, this.description);

  final String title;
  final String description;
}

/// Anonymization happens before segmentation and analysis, so no later
/// stage (and no language model) ever sees identifiable data.
class AnalysisPipeline {
  AnalysisPipeline({
    this._languageModelAnalyzer,
    SemanticAnalyzer? fallbackAnalyzer,
  }) : _fallbackAnalyzer = fallbackAnalyzer ?? LocalSemanticAnalyzer();

  final _preprocessor = const TextPreprocessor();
  final _anonymizer = Anonymizer();
  final _segmenter = const DocumentSegmenter();
  final _extractor = StructuredExtractor();

  final SemanticAnalyzer? _languageModelAnalyzer;
  final SemanticAnalyzer _fallbackAnalyzer;

  Future<AnalyzedReport> run({
    required String title,
    required String rawText,
    String? patient,
    void Function(PipelineStage stage)? onStageStarted,
  }) async {
    final stopwatch = Stopwatch()..start();

    onStageStarted?.call(PipelineStage.preprocessing);
    final cleanText = _preprocessor.clean(rawText);

    onStageStarted?.call(PipelineStage.anonymization);
    final anonymization = _anonymizer.anonymize(cleanText);
    // The title may also contain the patient's name.
    final safeTitle = _anonymizer.anonymize(title.trim()).text;

    onStageStarted?.call(PipelineStage.structuring);
    final document = _segmenter.segment(anonymization.text);
    final structuredData = _extractor.extract(document);

    onStageStarted?.call(PipelineStage.semanticAnalysis);
    final semanticAnalysis = await _analyzeSemantics(document);

    return AnalyzedReport(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: safeTitle,
      createdAt: DateTime.now(),
      anonymization: anonymization,
      structuredData: structuredData,
      semanticAnalysis: semanticAnalysis,
      wordCount: RegExp(r'\S+').allMatches(cleanText).length,
      processingTime: stopwatch.elapsed,
      patient: normalizePatientName(patient),
    );
  }

  Future<SemanticAnalysis> _analyzeSemantics(SegmentedDocument document) async {
    final languageModel = _languageModelAnalyzer;
    if (languageModel == null) return _fallbackAnalyzer.analyze(document);

    try {
      return await languageModel.analyze(document);
    } catch (error) {
      final fallback = await _fallbackAnalyzer.analyze(document);
      return fallback.withNotice(
        'A IA não pôde ser usada ($error). '
        'Foi aplicada a análise local com TF-IDF e léxico clínico.',
      );
    }
  }
}
