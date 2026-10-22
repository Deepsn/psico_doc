import 'package:flutter_test/flutter_test.dart';
import 'package:psico_sintese/models/semantic_analysis.dart';
import 'package:psico_sintese/nlp/preprocessing/document_segmenter.dart';
import 'package:psico_sintese/nlp/semantic/gemma_semantic_analyzer.dart';
import 'package:psico_sintese/nlp/semantic/text_generator.dart';

/// Stands in for the on-device model and returns a fixed reply.
class FakeGenerator implements TextGenerator {
  FakeGenerator(this.reply);

  final String reply;
  String? receivedPrompt;

  @override
  Future<String> generate({
    required String systemInstruction,
    required String prompt,
  }) async {
    receivedPrompt = prompt;
    return reply;
  }
}

void main() {
  final document = const DocumentSegmenter().segment(
    '[NOME_1] relata ansiedade e insônia.',
  );

  GemmaSemanticAnalyzer analyzerReplying(String reply) => GemmaSemanticAnalyzer(
    generator: FakeGenerator(reply),
    modelName: 'Gemma 4 E2B',
  );

  test('reads JSON even when the model wraps it in text and fences', () async {
    final analysis = await analyzerReplying('''
Aqui está a análise:
```json
{
  "resumo": "[NOME_1] apresenta ansiedade e insônia.",
  "pontos_chave": ["Queixa de ansiedade"],
  "sintomas": ["ansiedade generalizada", "insônia inicial"],
  "temas": ["trabalho"]
}
```''').analyze(document);

    expect(analysis.engine, AnalysisEngine.gemma);
    expect(analysis.modelName, 'Gemma 4 E2B');
    expect(analysis.summary, '[NOME_1] apresenta ansiedade e insônia.');
    expect(analysis.keyPoints, ['Queixa de ansiedade']);
    // Free text is mapped to the lexicon names used across the dashboard.
    expect(analysis.symptoms, ['Ansiedade', 'Alterações do sono']);
    expect(analysis.themes, ['Trabalho']);
  });

  test('sends the anonymized document as the prompt', () async {
    final generator = FakeGenerator('{"resumo": "Resumo."}');

    await GemmaSemanticAnalyzer(
      generator: generator,
      modelName: 'Gemma 4 E2B',
    ).analyze(document);

    expect(generator.receivedPrompt, contains('[NOME_1] relata ansiedade'));
  });

  test('fails on replies without JSON, so the pipeline falls back', () {
    expect(
      analyzerReplying('Desculpe, não posso ajudar.').analyze(document),
      throwsFormatException,
    );
    expect(
      analyzerReplying('{"resumo": ""}').analyze(document),
      throwsFormatException,
    );
  });
}
