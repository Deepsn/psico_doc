enum AnalysisEngine {
  gemma('Gemma (no dispositivo)'),

  remote('IA na nuvem'),

  local('Análise local (TF-IDF + léxico)');

  const AnalysisEngine(this.label);

  final String label;

  bool get usesLanguageModel => this != local;
}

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
