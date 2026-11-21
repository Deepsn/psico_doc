enum AnalysisEngine {
  gemma('Gemma (no dispositivo)'),

  remote('IA na nuvem'),

  local('Análise local');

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

  factory SemanticAnalysis.fromJson(Map<String, dynamic> json) {
    return SemanticAnalysis(
      summary: json['summary'] as String,
      keyPoints: [...(json['key_points'] as List).cast<String>()],
      symptoms: [...(json['symptoms'] as List).cast<String>()],
      themes: [...(json['themes'] as List).cast<String>()],
      engine: AnalysisEngine.values.firstWhere(
        (engine) => engine.name == json['engine'],
        orElse: () => AnalysisEngine.local,
      ),
      modelName: json['model_name'] as String?,
      notice: json['notice'] as String?,
    );
  }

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

  Map<String, dynamic> toJson() => {
    'summary': summary,
    'key_points': keyPoints,
    'symptoms': symptoms,
    'themes': themes,
    'engine': engine.name,
    'model_name': modelName,
    'notice': notice,
  };
}
