import '../../models/report_template.dart';
import '../anonymization/anonymizer.dart';
import '../preprocessing/text_preprocessor.dart';
import 'local_template_generator.dart';
import 'template_generator.dart';

class TemplateImportResult {
  const TemplateImportResult({
    required this.template,
    required this.usedLanguageModel,
    this.notice,
  });

  final ReportTemplate template;
  final bool usedLanguageModel;

  /// Explains why the language model could not be used, when that happens.
  final String? notice;
}

/// Creates a template from an imported document.
///
/// The document is cleaned and anonymized first, so neither the model nor
/// the resulting template ever sees the patient's personal data.
class TemplateImporter {
  TemplateImporter({
    this._languageModelGenerator,
    TemplateGenerator? fallbackGenerator,
  }) : _fallbackGenerator = fallbackGenerator ?? const LocalTemplateGenerator();

  final TemplateGenerator? _languageModelGenerator;
  final TemplateGenerator _fallbackGenerator;
  final _preprocessor = const TextPreprocessor();
  final _anonymizer = Anonymizer();

  Future<TemplateImportResult> import(String documentText) async {
    final cleanText = _preprocessor.clean(documentText);
    if (cleanText.isEmpty) {
      throw const FormatException('o documento está vazio');
    }
    final safeText = _anonymizer.anonymize(cleanText).text;

    final languageModel = _languageModelGenerator;
    String? notice;
    if (languageModel != null) {
      try {
        return TemplateImportResult(
          template: await languageModel.generate(safeText),
          usedLanguageModel: true,
        );
      } catch (error) {
        notice =
            'O modelo Gemma não pôde ser usado ($error). '
            'O modelo foi criado a partir da estrutura do documento.';
      }
    }

    return TemplateImportResult(
      template: await _fallbackGenerator.generate(safeText),
      usedLanguageModel: false,
      notice: notice,
    );
  }
}
