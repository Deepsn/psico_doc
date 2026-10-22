import 'package:flutter_test/flutter_test.dart';
import 'package:psico_sintese/nlp/preprocessing/document_segmenter.dart';
import 'package:psico_sintese/nlp/preprocessing/text_preprocessor.dart';

void main() {
  group('TextPreprocessor', () {
    const preprocessor = TextPreprocessor();

    test('normalizes line breaks, spaces and blank lines', () {
      final text = preprocessor.clean('Linha  um\r\n\r\n\r\n\tLinha dois  ');

      expect(text, 'Linha um\n\nLinha dois');
    });

    test('joins words hyphenated across lines', () {
      expect(preprocessor.clean('A pa-\nciente relata'), 'A paciente relata');
    });
  });

  group('DocumentSegmenter', () {
    const segmenter = DocumentSegmenter();

    test('splits sections by known and upper-case headings', () {
      final sections = segmenter.splitSections(
        'LAUDO PSICOLÓGICO\n'
        '1. Identificação\nNome: [NOME_1]\n'
        'Conclusão: Quadro compatível com ansiedade.\n'
        'Análise do desempenho não é um título.',
      );

      expect(sections.map((s) => s.title), ['Identificação', 'Conclusão']);
      expect(sections.last.content, contains('Análise do desempenho'));
    });

    test(
      'treats session notes as sections and skips headings as sentences',
      () {
        final document = segmenter.segment(
          'Motivo do encaminhamento\nDificuldade escolar.\n'
          'Sessão de 10/01/2024\nRelata tristeza.',
        );

        expect(document.sections.map((s) => s.title), [
          'Motivo do encaminhamento',
          'Sessão de 10/01/2024',
        ]);
        expect(document.sentences, [
          'Dificuldade escolar.',
          'Relata tristeza.',
        ]);
      },
    );

    test('splits sentences without breaking on abbreviations', () {
      final sentences = segmenter.splitSentences(
        'Encaminhada pela Dra. [NOME_2] em 2024. Relata insônia! '
        'Prontuário n. 12 consta.',
      );

      expect(sentences, [
        'Encaminhada pela Dra. [NOME_2] em 2024.',
        'Relata insônia!',
        'Prontuário n. 12 consta.',
      ]);
    });
  });
}
