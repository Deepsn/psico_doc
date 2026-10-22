import 'package:flutter_test/flutter_test.dart';
import 'package:psico_sintese/models/semantic_analysis.dart';
import 'package:psico_sintese/nlp/preprocessing/document_segmenter.dart';
import 'package:psico_sintese/nlp/semantic/clinical_lexicon.dart';
import 'package:psico_sintese/nlp/semantic/extractive_summarizer.dart';
import 'package:psico_sintese/nlp/semantic/local_semantic_analyzer.dart';

void main() {
  group('ClinicalLexicon', () {
    final lexicon = ClinicalLexicon();

    test('ignores negated symptoms', () {
      final symptoms = lexicon.findSymptoms([
        'Nega ideação suicida, mas relata ansiedade e insônia.',
        'Não apresenta agressividade.',
      ]);

      expect(symptoms, containsAll(['Ansiedade', 'Alterações do sono']));
      expect(symptoms, isNot(contains('Ideação suicida')));
      expect(symptoms, isNot(contains('Agressividade')));
    });

    test('normalizes free-text symptoms to lexicon names', () {
      expect(lexicon.normalizeSymptom('ansiedade generalizada'), 'Ansiedade');
      expect(lexicon.normalizeSymptom('tiques motores'), 'Tiques motores');
    });
  });

  group('ExtractiveSummarizer', () {
    test('keeps the selected sentences in their original order', () {
      const sentences = [
        'A paciente compareceu pontualmente a todas as sessões agendadas.',
        'A avaliação indica prejuízo atencional leve associado à ansiedade.',
        'O ambiente da sala estava silencioso e bem iluminado hoje.',
        'Recomenda-se psicoterapia focada no manejo da ansiedade e atenção.',
        'A ansiedade interfere na atenção durante as tarefas do trabalho.',
      ];

      final summary = const ExtractiveSummarizer(
        maxSentences: 2,
      ).summarize(sentences);

      expect(summary, hasLength(2));
      expect(
        sentences.indexOf(summary[0]),
        lessThan(sentences.indexOf(summary[1])),
      );
      expect(summary, isNot(contains(sentences[2])));
    });
  });

  test('LocalSemanticAnalyzer builds a complete analysis', () async {
    final document = const DocumentSegmenter().segment(
      'A paciente relata tristeza e choro frequente após o falecimento do pai. '
      'Refere isolamento social e perda de apetite nas últimas semanas. '
      'O quadro é compatível com luto complicado, sem ideação suicida. '
      'Recomenda-se psicoterapia semanal e reavaliação em três meses.',
    );

    final analysis = await LocalSemanticAnalyzer().analyze(document);

    expect(analysis.engine, AnalysisEngine.local);
    expect(analysis.summary, isNotEmpty);
    expect(analysis.symptoms, contains('Humor deprimido'));
    expect(analysis.symptoms, isNot(contains('Ideação suicida')));
    expect(analysis.themes, containsAll(['Luto e perdas', 'Família']));
  });
}
