import 'dart:convert';

import '../../models/analyzed_report.dart';
import '../../models/report_template.dart';
import '../semantic/text_generator.dart';
import 'report_field_mapper.dart';

class LanguageModelFieldMapper implements ReportFieldMapper {
  LanguageModelFieldMapper(this._generator);

  final TextGenerator _generator;

  /// Leaves room in the on-device model's context window for the field list,
  /// the analysis results and the answer.
  static const maxDocumentCharacters = 4500;

  static const _systemInstruction = '''
Você ajuda psicólogos a preencher um modelo de laudo a partir de um laudo já analisado. Os dados pessoais foram trocados por marcadores como [NOME_1].
Tarefa: preencher cada campo do modelo com as informações do laudo.
Regras:
- Use somente informações presentes no laudo ou na análise; nunca invente dados, resultados ou conclusões.
- Se o laudo não tiver a informação de um campo, use "".
- Mantenha os marcadores como [NOME_1] exatamente como estão.
- Escreva em português do Brasil, em linguagem técnica e objetiva.
- Campos "text" e "date": resposta curta (datas no formato dd/mm/aaaa).
- Campos "multiline": um ou mais parágrafos.
- Campos "dropdown" e "singleChoice": exatamente uma das opções, ou "".
- Campos "multiChoice": lista com as opções que se aplicam, copiadas exatamente.
- Responda somente com um objeto JSON, sem nenhum texto antes ou depois, neste formato:
{"campos": {"id-do-campo": "valor", "id-de-multiChoice": ["opção"]}}''';

  @override
  Future<TemplateFieldValues> map(
    AnalyzedReport report,
    ReportTemplate template,
  ) async {
    final reply = await _generator.generate(
      systemInstruction: _systemInstruction,
      prompt: _prompt(report, template),
    );
    final answers = _decodeJson(reply)['campos'];
    if (answers is! Map) {
      throw const FormatException('o modelo não preencheu os campos');
    }

    return {
      for (final field in template.fields)
        field.id: fitValueToField(field, _answerText(answers[field.id])),
    };
  }

  String _prompt(AnalyzedReport report, ReportTemplate template) {
    final analysis = report.semanticAnalysis;
    final data = report.structuredData;
    final text = report.anonymizedText;
    final document = text.length > maxDocumentCharacters
        ? text.substring(0, maxDocumentCharacters)
        : text;
    final fields = [
      for (final field in template.fields)
        {
          'id': field.id,
          'rotulo': field.label,
          'tipo': field.type.name,
          if (fieldHasOptions(field)) 'opcoes': field.options,
        },
    ];

    return [
      'Campos do modelo:',
      jsonEncode(fields),
      '',
      'Análise do laudo:',
      'Resumo: ${analysis.summary}',
      if (analysis.keyPoints.isNotEmpty)
        'Pontos-chave: ${analysis.keyPoints.join('; ')}',
      if (analysis.symptoms.isNotEmpty)
        'Sintomas e queixas: ${analysis.symptoms.join(', ')}',
      if (data.age != null) 'Idade: ${data.age}',
      if (data.sessionCount != null) 'Número de sessões: ${data.sessionCount}',
      for (final test in data.tests)
        'Teste: ${test.fullName} (${test.name})'
            '${test.score == null ? '' : ', pontuação ${test.score}'}'
            '${test.classification == null ? '' : ', ${test.classification}'}',
      '',
      'Laudo anonimizado:',
      document,
    ].join('\n');
  }

  String _answerText(Object? answer) => switch (answer) {
    String text => text,
    List items => items.whereType<String>().join(', '),
    num number => '$number',
    _ => '',
  };

  /// Small models sometimes add text or ```json fences around the object.
  Map<String, dynamic> _decodeJson(String reply) {
    final start = reply.indexOf('{');
    final end = reply.lastIndexOf('}');
    if (start == -1 || end < start) {
      throw const FormatException('o modelo não respondeu em JSON');
    }
    return jsonDecode(reply.substring(start, end + 1)) as Map<String, dynamic>;
  }
}
