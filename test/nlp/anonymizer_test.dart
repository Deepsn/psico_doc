import 'package:flutter_test/flutter_test.dart';
import 'package:psico_sintese/data/sample_reports.dart';
import 'package:psico_sintese/models/anonymization.dart';
import 'package:psico_sintese/nlp/anonymization/anonymizer.dart';

void main() {
  final anonymizer = Anonymizer();

  test('replaces structured identifiers', () {
    final result = anonymizer.anonymize(
      'CPF: 123.456.789-09, RG: 12.345.678-9, tel. (11) 98765-4321, '
      'e-mail ana@email.com, CEP 01234-567, CRP 06/123456, '
      'Data de nascimento: 14/05/1990.',
    );

    expect(
      result.text,
      'CPF: [CPF_1], RG: [RG_1], tel. [TELEFONE_1], '
      'e-mail [EMAIL_1], CEP [CEP_1], CRP [CRP_1], '
      'Data de nascimento: [DATA_NASCIMENTO_1].',
    );
  });

  test('keeps clinical dates and test scores', () {
    final result = anonymizer.anonymize(
      'Sessão de 12/02/2024: no TEADI obteve percentil 25.',
    );

    expect(result.text, 'Sessão de 12/02/2024: no TEADI obteve percentil 25.');
  });

  test('recognizes names after triggers and titles', () {
    final result = anonymizer.anonymize(
      'Paciente: Mariana Alves Ferreira\n'
      'Encaminhada pela Dra. Ana Lima. A mãe, Joana Souza, acompanhou.',
    );

    expect(
      result.text,
      'Paciente: [NOME_1]\n'
      'Encaminhada pela Dra. [NOME_2]. A mãe, [NOME_3], acompanhou.',
    );
  });

  test('uses the same placeholder for later mentions of a name', () {
    final result = anonymizer.anonymize(
      'Nome: Carlos Eduardo Ramos\nCarlos relata tristeza. RAMOS assina.',
    );

    expect(
      result.text,
      'Nome: [NOME_1]\n[NOME_1] relata tristeza. [NOME_1] assina.',
    );
    expect(result.entities.single.occurrences, 3);
  });

  test('finds common first names without triggers (gazetteer)', () {
    final result = anonymizer.anonymize('Hoje Pedro Henrique chegou cedo.');

    expect(result.text, 'Hoje [NOME_1] chegou cedo.');
  });

  test('ignores capitalized words that are not names', () {
    final result = anonymizer.anonymize('Pai: Não informado.');

    expect(result.text, 'Pai: Não informado.');
    expect(result.entities, isEmpty);
  });

  test('does not take titles or city names for people', () {
    final result = anonymizer.anonymize(
      'Solicitante: Dr. Ricardo Menezes\nSão Paulo, 25 de março de 2024.',
    );

    expect(
      result.text,
      'Solicitante: Dr. [NOME_1]\nSão Paulo, 25 de março de 2024.',
    );
  });

  test('removes all personal data from the sample reports', () {
    const personalData = [
      'Mariana', 'Ferreira', '123.456.789-09', '98765-4321', 'Ricardo', //
      'Ana Paula', 'Acácias', 'Pedro', 'Juliana', 'Costa', '2024/0457',
      'Carlos', 'Ramos', '3456-7890', '88213', '14/05/1990', '03/09/2015',
    ];

    for (final sample in sampleReports) {
      final result = anonymizer.anonymize(sample.text);
      for (final value in personalData) {
        expect(result.text, isNot(contains(value)), reason: sample.title);
      }
      expect(
        result.entities.map((e) => e.type),
        contains(SensitiveDataType.personName),
      );
    }
  });
}
