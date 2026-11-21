import '../../models/segmented_document.dart';
import '../../models/semantic_analysis.dart';
import '../common/text_patterns.dart';
import 'clinical_lexicon.dart';
import 'extractive_summarizer.dart';
import 'semantic_analyzer.dart';

class LocalSemanticAnalyzer implements SemanticAnalyzer {
  final _summarizer = const ExtractiveSummarizer();
  final _lexicon = ClinicalLexicon();

  static const _maxKeyPoints = 4;

  static final _recommendationCue = anyTermPattern(
    splitTerms(
      'recomend*, suger*, encaminh*, indica-se, orientação aos, '
      'orientação à, orientações',
    ),
  );

  @override
  Future<SemanticAnalysis> analyze(SegmentedDocument document) async {
    final sentences = document.sentences;
    var summarySentences = _summarizer.summarize(sentences);
    if (summarySentences.isEmpty) summarySentences = sentences.take(3).toList();

    final keyPoints = sentences
        .where(_recommendationCue.hasMatch)
        .where((sentence) => !summarySentences.contains(sentence))
        .take(_maxKeyPoints)
        .toList();

    return SemanticAnalysis(
      summary: summarySentences.join(' '),
      keyPoints: keyPoints,
      symptoms: _lexicon.findSymptoms(sentences),
      themes: _lexicon.findThemes(sentences),
      engine: AnalysisEngine.local,
    );
  }
}
