import 'dart:convert';

import '../../models/report_template.dart';
import '../semantic/text_generator.dart';
import 'template_generator.dart';

/// Asks the on-device Gemma model to describe a document's structure as a form.
class GemmaTemplateGenerator implements TemplateGenerator {
  GemmaTemplateGenerator(this._generator);

  final TextGenerator _generator;

  /// Keeps system instruction + document + answer inside the model's context
  /// window. The structure of a laudo is usually clear from its first pages.
  static const maxDocumentCharacters = 6000;

  static const _systemInstruction = '''
Você ajuda psicólogos a criar modelos de laudo em forma de formulário. Você recebe um documento de exemplo já anonimizado.
Tarefa: identificar a estrutura do documento (seções, títulos e campos a preencher) e descrevê-la como um formulário reutilizável.
Regras:
- Os campos representam a estrutura, não o conteúdo: nunca copie dados do paciente, resultados ou conclusões do documento.
- Use rótulos curtos em português do Brasil, na ordem em que aparecem no documento.
- Tipos permitidos:
  "text" para texto curto (nome, idade, escolaridade);
  "multiline" para texto longo (seções como Demanda, Análise, Conclusão);
  "date" para datas;
  "dropdown" para escolher uma opção de uma lista longa;
  "singleChoice" para escolher uma entre poucas alternativas;
  "multiChoice" para marcar várias alternativas.
- Preencha "opcoes" somente nos tipos dropdown, singleChoice e multiChoice.
- Responda somente com um objeto JSON, sem nenhum texto antes ou depois, neste formato:
{
  "nome": "nome curto do modelo",
  "descricao": "uma frase sobre o tipo de documento",
  "campos": [
    {"rotulo": "Nome", "tipo": "text", "opcoes": [], "obrigatorio": false}
  ]
}''';

  @override
  Future<ReportTemplate> generate(String documentText) async {
    final document = documentText.length > maxDocumentCharacters
        ? documentText.substring(0, maxDocumentCharacters)
        : documentText;
    final reply = await _generator.generate(
      systemInstruction: _systemInstruction,
      prompt: 'Crie o modelo a partir deste documento:\n\n$document',
    );

    final json = _decodeJson(reply);
    final builder = TemplateFieldBuilder();
    for (final item in (json['campos'] as List? ?? const [])) {
      if (item is! Map) continue;
      final label = item['rotulo'];
      if (label is! String) continue;
      builder.add(
        label: label,
        type: _fieldType(item['tipo']),
        options: [
          for (final option in (item['opcoes'] as List? ?? const []))
            if (option is String) option,
        ],
        required: item['obrigatorio'] == true,
      );
    }
    if (builder.isEmpty) {
      throw const FormatException('o modelo não identificou nenhum campo');
    }

    final name = (json['nome'] as String?)?.trim() ?? '';
    return ReportTemplate(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.isEmpty ? 'Modelo importado' : name,
      description: (json['descricao'] as String?)?.trim() ?? '',
      content: '',
      fields: builder.fields,
    );
  }

  ReportFieldType _fieldType(Object? value) =>
      ReportFieldType.values.firstWhere(
        (type) => type.name == value,
        orElse: () => ReportFieldType.text,
      );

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
