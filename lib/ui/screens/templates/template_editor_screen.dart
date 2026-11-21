import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/templates_controller.dart';
import '../../../models/report_template.dart';
import '../../widgets/responsive_list_view.dart';

class TemplateEditorScreen extends StatefulWidget {
  const TemplateEditorScreen({super.key, this.template, bool? isNew})
    : isNew = isNew ?? template == null;

  final ReportTemplate? template;

  /// True for templates not saved yet, such as one generated from a document.
  final bool isNew;

  @override
  State<TemplateEditorScreen> createState() => _TemplateEditorScreenState();
}

class _FieldDraft {
  _FieldDraft([ReportTemplateField? field])
    : id = field?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      label = TextEditingController(text: field?.label),
      options = TextEditingController(text: field?.options.join(', ')),
      type = field?.type ?? ReportFieldType.text,
      required = field?.required ?? false;

  final String id;
  final TextEditingController label;
  final TextEditingController options;
  ReportFieldType type;
  bool required;

  ReportTemplateField toField() => ReportTemplateField(
    id: id,
    label: label.text.trim(),
    type: type,
    options: [
      for (final option in options.text.split(','))
        if (option.trim().isNotEmpty) option.trim(),
    ],
    required: required,
  );

  void dispose() {
    label.dispose();
    options.dispose();
  }
}

class _TemplateEditorScreenState extends State<TemplateEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.template?.name,
  );
  late final _descriptionController = TextEditingController(
    text: widget.template?.description,
  );
  late final List<_FieldDraft> _fields = [
    for (final field in widget.template?.fields ?? const []) _FieldDraft(field),
  ];

  bool get _isNew => widget.isNew;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    for (final field in _fields) {
      field.dispose();
    }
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
      content: widget.template?.content ?? '',
      fields: [for (final field in _fields) field.toField()],
    );
    await context.read<TemplatesController>().save(template);
    if (mounted) Navigator.of(context).pop();
  }

  void _addField() => setState(() => _fields.add(_FieldDraft()));

  void _removeField(int index) {
    final field = _fields.removeAt(index);
    field.dispose();
    setState(() {});
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Campo obrigatório' : null;

  String _typeLabel(ReportFieldType type) => switch (type) {
    ReportFieldType.text => 'Texto curto',
    ReportFieldType.multiline => 'Texto longo',
    ReportFieldType.dropdown => 'Lista suspensa',
    ReportFieldType.singleChoice => 'Seleção única',
    ReportFieldType.multiChoice => 'Seleção múltipla',
    ReportFieldType.date => 'Data',
  };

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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Campos do formulário',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                FilledButton.icon(
                  onPressed: _addField,
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar campo'),
                ),
              ],
            ),
            if (_fields.isEmpty)
              const Text(
                'Adicione campos para transformar este modelo em um formulário.',
              ),
            for (var index = 0; index < _fields.length; index++)
              _FieldEditor(
                key: ValueKey(_fields[index].id),
                draft: _fields[index],
                typeLabel: _typeLabel,
                onChanged: () => setState(() {}),
                onRemove: () => _removeField(index),
              ),
            if (widget.template?.fields.isEmpty ?? false)
              const Text(
                'Este modelo antigo ainda possui texto salvo. Ele continuará disponível para uso, '
                'mas novos campos serão usados como formulário.',
              ),
          ],
        ),
      ),
    );
  }
}

class _FieldEditor extends StatelessWidget {
  const _FieldEditor({
    super.key,
    required this.draft,
    required this.typeLabel,
    required this.onChanged,
    required this.onRemove,
  });

  final _FieldDraft draft;
  final String Function(ReportFieldType) typeLabel;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  bool get _hasOptions =>
      draft.type == ReportFieldType.dropdown ||
      draft.type == ReportFieldType.singleChoice ||
      draft.type == ReportFieldType.multiChoice;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: draft.label,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Informe um rótulo'
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Rótulo do campo',
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onRemove,
                  tooltip: 'Remover campo',
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            DropdownButtonFormField<ReportFieldType>(
              initialValue: draft.type,
              decoration: const InputDecoration(labelText: 'Tipo de campo'),
              items: [
                for (final type in ReportFieldType.values)
                  DropdownMenuItem(value: type, child: Text(typeLabel(type))),
              ],
              onChanged: (type) {
                if (type == null) return;
                draft.type = type;
                onChanged();
              },
            ),
            if (_hasOptions)
              TextField(
                controller: draft.options,
                decoration: const InputDecoration(
                  labelText: 'Opções',
                  helperText: 'Separe cada opção por vírgula.',
                ),
              ),
            CheckboxListTile(
              value: draft.required,
              onChanged: (value) {
                draft.required = value ?? false;
                onChanged();
              },
              contentPadding: EdgeInsets.zero,
              title: const Text('Campo obrigatório'),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
        ),
      ),
    );
  }
}
