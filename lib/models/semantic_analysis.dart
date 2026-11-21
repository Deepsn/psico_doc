/// Which technique produced the semantic analysis of a report.
enum AnalysisEngine {
  /// A Gemma model running on the device (flutter_edge_ai).
  gemma('Gemma (no dispositivo)'),

  /// A hosted model reached through the API configured in `.env`.
  remote('IA na nuvem'),

  /// Classical NLP only: TF-IDF extractive summary and clinical lexicons.
  local('Análise local (TF-IDF + léxico)');

  const AnalysisEngine(this.label);

  final String label;

  /// True when a language model (on the device or hosted) wrote the analysis.
  bool get usesLanguageModel => this != local;
}

/// Summary, key points, symptoms and themes of a report.
class SemanticAnalysis {
  const SemanticAnalysis({
    required this.summary,
    required this.keyPoints,
    required this.symptoms,
    required this.themes,
    required this.engine,
    this.modelName,
    this.notice,
  });

  final String summary;
  final List<String> keyPoints;
  final List<String> symptoms;
  final List<String> themes;
  final AnalysisEngine engine;
  final String? modelName;

  /// Explains anything the professional should know about how the analysis
  /// was produced, e.g. that the language model was unavailable.
  final String? notice;

  SemanticAnalysis withNotice(String notice) => SemanticAnalysis(
    summary: summary,
    keyPoints: keyPoints,
    symptoms: symptoms,
    themes: themes,
    engine: engine,
    modelName: modelName,
    notice: notice,
  );
}
