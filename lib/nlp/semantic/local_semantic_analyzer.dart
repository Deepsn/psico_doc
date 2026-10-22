import '../../models/segmented_document.dart';
import '../../models/semantic_analysis.dart';
import '../common/text_patterns.dart';
import 'clinical_lexicon.dart';
import 'extractive_summarizer.dart';
import 'semantic_analyzer.dart';

/// Semantic analysis using only classical NLP: TF-IDF extractive summary
/// and keyword lexicons. Works offline on any device, and is used whenever
/// the language model is disabled or unavailable.
class LocalSemanticAnalyzer implements SemanticAnalyzer {
  final _summarizer = const ExtractiveSummarizer();
  final _lexicon = ClinicalLexicon();

  static const _maxKeyPoints = 4;

  /// Sentences with recommendations or referrals become key points.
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
