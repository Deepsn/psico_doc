import 'package:flutter_test/flutter_test.dart';
import 'package:psico_sintese/nlp/extraction/structured_extractor.dart';
import 'package:psico_sintese/nlp/preprocessing/document_segmenter.dart';

void main() {
  final extractor = StructuredExtractor();
  const segmenter = DocumentSegmenter();

  test('extracts test results with score and classification', () {
    final data = extractor.extract(
      segmenter.segment(
        'No NEUPSILIN, apresentou desempenho médio inferior em memória. '
        'No TEADI, obteve percentil 25, classificação média inferior. '
        'O BAI indicou escore de 28 pontos, ansiedade moderada.',
      ),
    );

    final tests = {for (final test in data.tests) test.name: test};
    expect(tests.keys, containsAll(['NEUPSILIN', 'TEADI', 'BAI']));
    expect(tests['NEUPSILIN']!.score, isNull);
    expect(tests['NEUPSILIN']!.classification, 'Médio inferior');
    expect(tests['TEADI']!.score, 'Percentil 25');
    expect(tests['TEADI']!.classification, 'Média inferior');
    expect(tests['BAI']!.score, 'Escore 28');
  });

  test('extracts dates in chronological order and ignores invalid ones', () {
    final data = extractor.extract(
      segmenter.segment(
        'Alta prevista em 25 de março de 2024. '
        'Primeira sessão em 12/02/2024. Data inválida 31/02/2024.',
      ),
    );

    expect(data.dates.map((d) => d.raw), ['12/02/2024', '25 de março de 2024']);
  });

  test('extracts age and number of sessions', () {
    final data = extractor.extract(
      segmenter.segment('Idade: 8 anos e 7 meses\nForam realizadas 8 sessões.'),
    );

    expect(data.age, '8 anos e 7 meses');
    expect(data.sessionCount, 8);
  });
}
