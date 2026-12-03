import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/templates_controller.dart';
import '../../../models/report_template.dart';
import '../../widgets/responsive_list_view.dart';

class TemplateEditorScreen extends StatefulWidget {
  const TemplateEditorScreen({super.key, this.template, bool? isNew})
    : isNew = isNew ?? template == null;

  final ReportTemplate? template;

  final bool isNew;

  @override
  State<TemplateEditorScreen> createState() => _TemplateEditorScreenState();
}

class _FieldDraft {
  _FieldDraft([ReportTemplateField? field])
    : id = field?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      label = TextEditingController(text: field?.label),
      options = TextEditingController(text: field?.options.join(', ')),
      defaultValue = TextEditingController(text: field?.defaultValue),
      type = field?.type ?? ReportFieldType.text,
      required = field?.required ?? false,
      patientAttribute = field?.patientAttribute;

  final String id;
  final TextEditingController label;
  final TextEditingController options;
  final TextEditingController defaultValue;
  ReportFieldType type;
  bool required;
  PatientAttribute? patientAttribute;

  List<String> get optionList => [
    for (final option in options.text.split(','))
      if (option.trim().isNotEmpty) option.trim(),
  ];

  ReportTemplateField toField({required bool hasPatientField}) =>
      ReportTemplateField(
        id: id,
        label: label.text.trim(),
        type: type,
        options: optionList,
        required: required,
        defaultValue: type == ReportFieldType.patient
            ? ''
            : defaultValue.text.trim(),
        patientAttribute: hasPatientField && type.canUsePatientData
            ? patientAttribute
            : null,
      );

  void dispose() {
    label.dispose();
    options.dispose();
    defaultValue.dispose();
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

  bool get _hasPatientField =>
      _fields.any((field) => field.type == ReportFieldType.patient);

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
      fields: [
        for (final field in _fields)
          field.toField(hasPatientField: _hasPatientField),
      ],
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

  void _moveField(int index, int offset) {
    setState(() => _fields.insert(index + offset, _fields.removeAt(index)));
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
    ReportFieldType.patient => 'Paciente',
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
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 12,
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
                canUsePatientData: _hasPatientField,
                onChanged: () => setState(() {}),
                onRemove: () => _removeField(index),
                onMoveUp: index > 0 ? () => _moveField(index, -1) : null,
                onMoveDown: index < _fields.length - 1
                    ? () => _moveField(index, 1)
                    : null,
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
    required this.canUsePatientData,
    required this.onChanged,
    required this.onRemove,
    required this.onMoveUp,
    required this.onMoveDown,
  });

  final _FieldDraft draft;
  final String Function(ReportFieldType) typeLabel;
  final bool canUsePatientData;
  final VoidCallback onChanged;
  final VoidCallback onRemove;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  bool get _hasOptions =>
      draft.type == ReportFieldType.dropdown ||
      draft.type == ReportFieldType.singleChoice ||
      draft.type == ReportFieldType.multiChoice;

  String get _defaultValueHelper => switch (draft.type) {
    ReportFieldType.text || ReportFieldType.multiline =>
      'Texto já preenchido ao usar o modelo. Use ${ReportTemplate.todayToken} '
          'para a data atual.',
    ReportFieldType.date =>
      'Ex.: 01/01/2025, ou ${ReportTemplate.todayToken} para a data atual.',
    ReportFieldType.dropdown ||
    ReportFieldType.singleChoice => 'Deve ser uma das opções acima.',
    ReportFieldType.multiChoice =>
      'Opções marcadas por padrão, separadas por vírgula.',
    ReportFieldType.patient => '',
  };

  String? _validateDefaultValue(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty || !_hasOptions) return null;
    final options = draft.optionList;
    final defaults = draft.type == ReportFieldType.multiChoice
        ? [
            for (final option in text.split(','))
              if (option.trim().isNotEmpty) option.trim(),
          ]
        : [text];
    final unknown = defaults.where((option) => !options.contains(option));
    return unknown.isEmpty ? null : 'Opção inexistente: ${unknown.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          spacing: 16,
          children: [
            Row(
              spacing: 8,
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
                  onPressed: onMoveUp,
                  tooltip: 'Mover para cima',
                  icon: const Icon(Icons.arrow_upward),
                ),
                IconButton(
                  onPressed: onMoveDown,
                  tooltip: 'Mover para baixo',
                  icon: const Icon(Icons.arrow_downward),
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
            if (draft.type == ReportFieldType.patient)
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.info_outline),
                subtitle: Text(
                  'Lista os pacientes cadastrados. Outros campos podem ser '
                  'preenchidos com os dados do paciente escolhido.',
                ),
              )
            else ...[
              if (canUsePatientData && draft.type.canUsePatientData)
                DropdownButtonFormField<PatientAttribute?>(
                  initialValue: draft.patientAttribute,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Preencher com dado do paciente',
                    helperText:
                        'Atualizado ao escolher o paciente no formulário.',
                  ),
                  items: [
                    const DropdownMenuItem(child: Text('Não preencher')),
                    for (final attribute in PatientAttribute.values)
                      DropdownMenuItem(
                        value: attribute,
                        child: Text(attribute.label),
                      ),
                  ],
                  onChanged: (attribute) {
                    draft.patientAttribute = attribute;
                    onChanged();
                  },
                ),
              TextFormField(
                controller: draft.defaultValue,
                validator: _validateDefaultValue,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                minLines: 1,
                maxLines: draft.type == ReportFieldType.multiline ? 4 : 1,
                decoration: InputDecoration(
                  labelText: 'Valor padrão (opcional)',
                  helperText: _defaultValueHelper,
                  helperMaxLines: 2,
                ),
              ),
            ],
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
