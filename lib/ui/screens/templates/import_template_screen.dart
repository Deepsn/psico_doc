import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth_controller.dart';
import '../../../controllers/gemma_model_controller.dart';
import '../../../controllers/settings_controller.dart';
import '../../../nlp/templates/gemma_template_generator.dart';
import '../../../nlp/templates/template_importer.dart';
import '../../../services/document_text_reader.dart';
import '../../widgets/responsive_list_view.dart';
import '../auth/auth_gate.dart';
import 'template_editor_screen.dart';

/// Imports an example document and asks the AI to turn it into a template.
///
/// The generated template opens in the editor for review before saving.
class ImportTemplateScreen extends StatefulWidget {
  const ImportTemplateScreen({super.key});

  @override
  State<ImportTemplateScreen> createState() => _ImportTemplateScreenState();
}

class _ImportTemplateScreenState extends State<ImportTemplateScreen> {
  final _textController = TextEditingController();
  final _reader = const DocumentTextReader();
  String? _fileName;
  bool _isGenerating = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  bool get _usesLanguageModel =>
      context.read<SettingsController>().settings.useLanguageModel &&
      context.read<GemmaModelController>().isReady;

  Future<void> _pickFile() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Escolha o documento',
        type: FileType.custom,
        allowedExtensions: DocumentTextReader.supportedExtensions,
      );
      if (file == null) return;
      final text = _reader.read(
        fileName: file.name,
        bytes: await file.readAsBytes(),
      );
      if (!mounted) return;
      setState(() => _fileName = file.name);
      _textController.text = text;
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Não foi possível ler o arquivo: $error')),
      );
    }
  }

  Future<void> _generate() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final languageModel = context.read<GemmaModelController>();
    final importer = TemplateImporter(
      languageModelGenerator: _usesLanguageModel
          ? GemmaTemplateGenerator(languageModel.generator)
          : null,
    );

    setState(() => _isGenerating = true);
    try {
      final result = await importer.import(_textController.text);
      final notice =
          result.notice ??
          (result.usedLanguageModel
              ? null
              : 'Modelo criado a partir da estrutura do documento, sem IA. '
                    'Ative o modelo de IA nas configurações para uma análise '
                    'mais completa.');
      if (notice != null) {
        messenger.showSnackBar(SnackBar(content: Text(notice)));
      }
      await navigator.pushReplacement(
        MaterialPageRoute(
          builder: (_) => RequirePermission(
            permission: AppPermissions.templates,
            child: TemplateEditorScreen(template: result.template, isNew: true),
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Não foi possível criar o modelo: $error')),
      );
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final languageModel = context.watch<GemmaModelController>();
    final usesLanguageModel =
        context.watch<SettingsController>().settings.useLanguageModel &&
        languageModel.isReady;

    return Scaffold(
      appBar: AppBar(title: const Text('Importar documento')),
      body: ResponsiveListView(
        maxContentWidth: 800,
        children: [
          ListTile(
            leading: Icon(Icons.auto_awesome, color: colors.primary),
            title: const Text('Criar modelo a partir de um documento'),
            subtitle: Text(
              usesLanguageModel
                  ? 'O ${languageModel.modelName} analisa a estrutura do '
                        'documento ${languageModel.isRemote ? 'na nuvem' : 'no próprio dispositivo'} '
                        'e sugere os campos do formulário. Dados pessoais são '
                        'anonimizados antes.'
                  : 'O modelo de IA não está ativo: os campos serão '
                        'identificados pela estrutura do documento (títulos, '
                        '"Rótulo:" e caixas de seleção).',
            ),
            tileColor: colors.surfaceContainerHigh,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _isGenerating ? null : _pickFile,
                icon: const Icon(Icons.upload_file),
                label: const Text('Escolher arquivo'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _fileName ??
                      'Formatos: ${DocumentTextReader.supportedExtensions.map((e) => '.$e').join(', ')}',
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          TextField(
            controller: _textController,
            enabled: !_isGenerating,
            minLines: 12,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            decoration: const InputDecoration(
              labelText: 'Conteúdo do documento',
              hintText: 'Escolha um arquivo ou cole aqui o texto do documento…',
              alignLabelWithHint: true,
            ),
          ),
          ListenableBuilder(
            listenable: _textController,
            builder: (context, _) => FilledButton.icon(
              onPressed: _isGenerating || _textController.text.trim().isEmpty
                  ? null
                  : _generate,
              icon: _isGenerating
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(_isGenerating ? 'Analisando…' : 'Gerar modelo'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
