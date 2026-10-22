import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/templates_controller.dart';
import '../../../models/report_template.dart';
import '../../widgets/responsive_list_view.dart';

/// Creates a new template, or edits [template] when given.
class TemplateEditorScreen extends StatefulWidget {
  const TemplateEditorScreen({super.key, this.template});

  final ReportTemplate? template;

  @override
  State<TemplateEditorScreen> createState() => _TemplateEditorScreenState();
}

class _TemplateEditorScreenState extends State<TemplateEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.template?.name,
  );
  late final _descriptionController = TextEditingController(
    text: widget.template?.description,
  );
  late final _contentController = TextEditingController(
    text: widget.template?.content,
  );

  bool get _isNew => widget.template == null;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final template = ReportTemplate(
      id:
          widget.template?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      content: _contentController.text,
    );
    await context.read<TemplatesController>().save(template);
    if (mounted) Navigator.of(context).pop();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Campo obrigatório' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'Novo modelo' : 'Editar modelo'),
        actions: [
          TextButton(onPressed: _save, child: const Text('Salvar')),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ResponsiveListView(
          maxContentWidth: 800,
          children: [
            TextFormField(
              controller: _nameController,
              validator: _required,
              decoration: const InputDecoration(labelText: 'Nome do modelo'),
            ),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Descrição (opcional)',
              ),
            ),
            TextFormField(
              controller: _contentController,
              validator: _required,
              minLines: 16,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                labelText: 'Conteúdo do modelo',
                alignLabelWithHint: true,
                helperMaxLines: 3,
                helperText:
                    'Use títulos como Identificação, Descrição da demanda, '
                    'Procedimento, Análise e Conclusão para que as seções sejam '
                    'reconhecidas. ${ReportTemplate.todayToken} é substituído '
                    'pela data de hoje.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
