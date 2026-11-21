import 'dart:convert';

import '../../models/segmented_document.dart';
import '../../models/semantic_analysis.dart';
import 'clinical_lexicon.dart';
import 'semantic_analyzer.dart';
import 'text_generator.dart';

/// Semantic analysis with a language model: the compact Gemma running on
/// the device, or a hosted model when one is configured.
class GemmaSemanticAnalyzer implements SemanticAnalyzer {
  GemmaSemanticAnalyzer({
    required this._generator,
    required this._modelName,
    this._engine = AnalysisEngine.gemma,
  });

  final TextGenerator _generator;
  final String _modelName;
  final AnalysisEngine _engine;
  final _lexicon = ClinicalLexicon();

  static const _systemInstruction = '''
Você é um assistente de apoio a psicólogos clínicos. Você recebe laudos e prontuários psicológicos já anonimizados.
Regras:
- Use somente informações presentes no texto. Nunca invente dados, diagnósticos ou resultados.
- Mantenha os marcadores de anonimização (por exemplo, [NOME_1]) exatamente como aparecem.
- Não liste sintomas que o texto descreve como negados ou ausentes.
- Escreva em português do Brasil, com linguagem técnica e objetiva.
- Responda somente com um objeto JSON, sem nenhum texto antes ou depois, neste formato:
{
  "resumo": "resumo clínico do documento em 3 a 5 frases",
  "pontos_chave": ["achados, resultados e encaminhamentos principais"],
  "sintomas": ["sintomas ou queixas presentes, em poucas palavras"],
  "temas": ["temas relevantes, como família, escola ou trabalho"]
}''';

  @override
  Future<SemanticAnalysis> analyze(SegmentedDocument document) async {
    final reply = await _generator.generate(
      systemInstruction: _systemInstruction,
      prompt: 'Analise o documento a seguir:\n\n${document.text}',
    );

    final json = _decodeJson(reply);
    final summary = (json['resumo'] as String?)?.trim() ?? '';
    if (summary.isEmpty) {
      throw const FormatException('o modelo não retornou um resumo');
    }

    return SemanticAnalysis(
      summary: summary,
      keyPoints: _stringList(json['pontos_chave']),
      symptoms: _stringList(
        json['sintomas'],
      ).map(_lexicon.normalizeSymptom).toSet().toList(),
      themes: _stringList(
        json['temas'],
      ).map(_lexicon.normalizeTheme).toSet().toList(),
      engine: _engine,
      modelName: _modelName,
    );
  }

  /// Small models sometimes add text or ```json fences around the object,
  /// so only the part between the first "{" and the last "}" is decoded.
  Map<String, dynamic> _decodeJson(String reply) {
    final start = reply.indexOf('{');
    final end = reply.lastIndexOf('}');
    if (start == -1 || end < start) {
      throw const FormatException('o modelo não respondeu em JSON');
    }
    return jsonDecode(reply.substring(start, end + 1)) as Map<String, dynamic>;
  }

  List<String> _stringList(Object? value) => [
    if (value is List)
      for (final item in value)
        if (item is String && item.trim().isNotEmpty) item.trim(),
  ];
}
