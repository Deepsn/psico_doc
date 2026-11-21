import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:psico_sintese/models/report_template.dart';
import 'package:psico_sintese/nlp/semantic/text_generator.dart';
import 'package:psico_sintese/nlp/templates/gemma_template_generator.dart';
import 'package:psico_sintese/nlp/templates/local_template_generator.dart';
import 'package:psico_sintese/nlp/templates/template_importer.dart';
import 'package:psico_sintese/services/document_text_reader.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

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

const _document = '''
LAUDO PSICOLÓGICO
1. IDENTIFICAÇÃO
Nome: João da Silva
Data de nascimento: 12/03/2015
Escolaridade: 3º ano
Sexo: ( ) Masculino ( ) Feminino
Instrumentos: [ ] Entrevista [x] WISC-IV [ ] Observação
2. DEMANDA
A escola solicitou avaliação por dificuldades de atenção em sala.
Conclusão:
Os resultados indicam desempenho dentro da média.
''';

void main() {
  group('LocalTemplateGenerator', () {
    test('finds labeled, date, choice and section fields', () async {
      final template = await const LocalTemplateGenerator().generate(_document);

      expect(template.name, 'Laudo psicológico');
      final byLabel = {for (final f in template.fields) f.label: f};
      expect(byLabel.keys, [
        'Nome',
        'Data de nascimento',
        'Escolaridade',
        'Sexo',
        'Instrumentos',
        'Demanda',
        'Conclusão',
      ]);
      expect(byLabel['Nome']!.type, ReportFieldType.text);
      expect(byLabel['Data de nascimento']!.type, ReportFieldType.date);
      expect(byLabel['Sexo']!.type, ReportFieldType.singleChoice);
      expect(byLabel['Sexo']!.options, ['Masculino', 'Feminino']);
      expect(byLabel['Instrumentos']!.type, ReportFieldType.multiChoice);
      expect(byLabel['Instrumentos']!.options, [
        'Entrevista',
        'WISC-IV',
        'Observação',
      ]);
      expect(byLabel['Demanda']!.type, ReportFieldType.multiline);
      expect(byLabel['Conclusão']!.type, ReportFieldType.multiline);
      expect(template.fields.map((f) => f.id).toSet(), hasLength(7));
    });

    test('rejects documents without any structure', () {
      expect(
        const LocalTemplateGenerator().generate('Texto corrido sem campos.'),
        throwsFormatException,
      );
    });
  });

  group('GemmaTemplateGenerator', () {
    test('parses the JSON reply, dropping choices without options', () async {
      final generator = GemmaTemplateGenerator(
        FakeGenerator('''```json
{"nome": "Avaliação infantil", "descricao": "Laudo escolar",
 "campos": [
  {"rotulo": "Nome", "tipo": "text", "opcoes": [], "obrigatorio": true},
  {"rotulo": "Sexo", "tipo": "singleChoice", "opcoes": ["M", "F"]},
  {"rotulo": "Escola", "tipo": "dropdown", "opcoes": []},
  {"rotulo": "nome", "tipo": "text"}
 ]}
```'''),
      );

      final template = await generator.generate('documento');

      expect(template.name, 'Avaliação infantil');
      expect(template.description, 'Laudo escolar');
      expect(template.fields.map((f) => f.label), ['Nome', 'Sexo', 'Escola']);
      expect(template.fields[0].required, isTrue);
      expect(template.fields[1].options, ['M', 'F']);
      expect(template.fields[2].type, ReportFieldType.text);
    });
  });

  group('TemplateImporter', () {
    test('anonymizes the document before the model sees it', () async {
      final fake = FakeGenerator(
        '{"nome": "X", "campos": [{"rotulo": "Nome", "tipo": "text"}]}',
      );
      final result = await TemplateImporter(
        languageModelGenerator: GemmaTemplateGenerator(fake),
      ).import(_document);

      expect(result.usedLanguageModel, isTrue);
      expect(fake.receivedPrompt, isNot(contains('João da Silva')));
    });

    test('falls back to the local generator when the model fails', () async {
      final result = await TemplateImporter(
        languageModelGenerator: GemmaTemplateGenerator(
          FakeGenerator('sem json'),
        ),
      ).import(_document);

      expect(result.usedLanguageModel, isFalse);
      expect(result.notice, contains('Gemma'));
      expect(result.template.fields, isNotEmpty);
    });
  });

  group('DocumentTextReader', () {
    const reader = DocumentTextReader();

    test('reads Latin-1 text files', () {
      final text = reader.read(
        fileName: 'laudo.TXT',
        bytes: Uint8List.fromList(latin1.encode('Conclusão: ok')),
      );
      expect(text, 'Conclusão: ok');
    });

    test('reads paragraphs from .docx files', () {
      const xml =
          '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
          '<w:body><w:p><w:r><w:t>Nome:</w:t></w:r><w:r><w:tab/><w:t>Ana</w:t></w:r></w:p>'
          '<w:p><w:r><w:t>Conclusão</w:t></w:r></w:p></w:body></w:document>';
      final archive = Archive()
        ..addFile(ArchiveFile.bytes('word/document.xml', utf8.encode(xml)));
      final bytes = Uint8List.fromList(ZipEncoder().encode(archive));

      expect(
        reader.read(fileName: 'laudo.docx', bytes: bytes),
        'Nome:\tAna\nConclusão',
      );
    });

    test('reads the lines of PDF files', () async {
      final pdf = PdfDocument();
      pdf.pages.add().graphics
        ..drawString(
          'Nome: Ana',
          PdfStandardFont(PdfFontFamily.helvetica, 12),
          bounds: const Rect.fromLTWH(0, 0, 300, 20),
        )
        ..drawString(
          'Idade: 10',
          PdfStandardFont(PdfFontFamily.helvetica, 12),
          bounds: const Rect.fromLTWH(0, 40, 300, 20),
        );
      final bytes = Uint8List.fromList(await pdf.save());
      pdf.dispose();

      final lines = reader
          .read(fileName: 'laudo.pdf', bytes: bytes)
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty);
      expect(lines, ['Nome: Ana', 'Idade: 10']);
    });

    test('rejects invalid PDFs and unsupported formats', () {
      expect(
        () => reader.read(
          fileName: 'laudo.pdf',
          bytes: Uint8List.fromList(utf8.encode('não é pdf')),
        ),
        throwsFormatException,
      );
      expect(
        () => reader.read(fileName: 'laudo.odt', bytes: Uint8List(0)),
        throwsFormatException,
      );
    });
  });
}
