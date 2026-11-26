import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth_controller.dart';
import '../../../controllers/reports_controller.dart';
import '../../../data/sample_reports.dart';
import '../../../models/client_filter.dart';
import '../../../models/report_template.dart';
import '../../breakpoints.dart';
import '../../formatters.dart';
import '../../widgets/pipeline_progress.dart';
import '../../widgets/responsive_list_view.dart';
import '../auth/auth_gate.dart';
import '../report_details/report_details_screen.dart';
import 'template_picker_sheet.dart';

class NewReportScreen extends StatefulWidget {
  const NewReportScreen({super.key});

  @override
  State<NewReportScreen> createState() => _NewReportScreenState();
}

class _NewReportScreenState extends State<NewReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _textController = TextEditingController();
  final _clientController = TextEditingController();
  final _clientFocusNode = FocusNode();
  ReportTemplate? _selectedTemplate;
  final Map<String, TextEditingController> _fieldControllers = {};
  final Map<String, dynamic> _fieldValues = {};
  int _formGeneration = 0;

  @override
  void initState() {
    super.initState();
    if (context.read<ReportsController>().clientFilter case SingleClient(
      :final client,
    )) {
      _clientController.text = client;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    _clientController.dispose();
    _clientFocusNode.dispose();
    for (final controller in _fieldControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _loadSample(SampleReport sample) {
    _clearForm();
    setState(() => _selectedTemplate = null);
    _titleController.text = sample.title;
    _textController.text = sample.text.trim();
  }

  Future<void> _useTemplate() async {
    final template = await showTemplatePicker(context);
    if (template == null || !mounted) return;
    if (_textController.text.trim().isNotEmpty &&
        !await _confirmReplaceText()) {
      return;
    }

    _clearForm();
    final today = formatDate(DateTime.now());
    setState(() {
      _selectedTemplate = template;
      _applyDefaults(template, today: today);
    });
    if (!template.isForm) {
      _textController.text = template.fill(today: today);
    }
    if (_titleController.text.trim().isEmpty) {
      _titleController.text = template.name;
    }
  }

  void _clearForm() {
    for (final controller in _fieldControllers.values) {
      controller.dispose();
    }
    _fieldControllers.clear();
    _fieldValues.clear();
    _textController.clear();
    _formGeneration++;
  }

  void _applyDefaults(ReportTemplate template, {required String today}) {
    for (final field in template.fields) {
      switch (field.type) {
        case ReportFieldType.text:
        case ReportFieldType.multiline:
        case ReportFieldType.date:
          _controllerFor(field).text = field.defaultText(today: today);
        case ReportFieldType.dropdown:
        case ReportFieldType.singleChoice:
          final option = field.defaultText(today: today);
          if (field.options.contains(option)) _fieldValues[field.id] = option;
        case ReportFieldType.multiChoice:
          final options = field.defaultOptions;
          if (options.isNotEmpty) _fieldValues[field.id] = options;
      }
    }
  }

  TextEditingController _controllerFor(ReportTemplateField field) {
    return _fieldControllers.putIfAbsent(field.id, TextEditingController.new);
  }

  Future<void> _pickDate(ReportTemplateField field) async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
      initialDate: DateTime.now(),
    );
    if (date != null) {
      _controllerFor(field).text = formatDate(date);
      setState(() {});
    }
  }

  String _formText() {
    final template = _selectedTemplate;
    if (template == null || !template.isForm) return _textController.text;
    return [
      for (final field in template.fields)
        '${field.label}: ${_valueFor(field)}',
    ].join('\n');
  }

  String _valueFor(ReportTemplateField field) {
    if (field.type == ReportFieldType.text ||
        field.type == ReportFieldType.multiline ||
        field.type == ReportFieldType.date) {
      return _controllerFor(field).text;
    }
    final value = _fieldValues[field.id];
    return value is List<String> ? value.join(', ') : value?.toString() ?? '';
  }

  Widget _buildTemplateField(ReportTemplateField field) {
    final decoration = InputDecoration(labelText: field.label);
    final validator = field.required
        ? (String? value) =>
              value == null || value.trim().isEmpty ? 'Campo obrigatório' : null
        : null;
    switch (field.type) {
      case ReportFieldType.text:
        return TextFormField(
          controller: _controllerFor(field),
          onChanged: (_) => setState(() {}),
          validator: validator,
          decoration: decoration,
        );
      case ReportFieldType.multiline:
        return TextFormField(
          controller: _controllerFor(field),
          onChanged: (_) => setState(() {}),
          validator: validator,
          minLines: 3,
          maxLines: 6,
          decoration: decoration,
        );
      case ReportFieldType.date:
        return TextFormField(
          controller: _controllerFor(field),
          readOnly: true,
          validator: validator,
          onTap: () => _pickDate(field),
          decoration: decoration.copyWith(
            suffixIcon: const Icon(Icons.calendar_today_outlined),
          ),
        );
      case ReportFieldType.dropdown:
        return DropdownButtonFormField<String>(
          initialValue: _fieldValues[field.id] as String?,
          validator: field.required
              ? (value) => value == null ? 'Campo obrigatório' : null
              : null,
          decoration: decoration,
          items: [
            for (final option in field.options)
              DropdownMenuItem(value: option, child: Text(option)),
          ],
          onChanged: (value) => setState(() => _fieldValues[field.id] = value),
        );
      case ReportFieldType.singleChoice:
        return FormField<String>(
          initialValue: _fieldValues[field.id] as String?,
          validator: field.required
              ? (value) => value == null ? 'Campo obrigatório' : null
              : null,
          builder: (state) => InputDecorator(
            decoration: decoration.copyWith(errorText: state.errorText),
            child: Column(
              children: [
                for (final option in field.options)
                  RadioListTile<String>(
                    value: option,
                    groupValue: state.value,
                    title: Text(option),
                    contentPadding: EdgeInsets.zero,
                    onChanged: (value) {
                      state.didChange(value);
                      setState(() => _fieldValues[field.id] = value);
                    },
                  ),
              ],
            ),
          ),
        );
      case ReportFieldType.multiChoice:
        final selected = List<String>.from(
          (_fieldValues[field.id] as List<String>?) ?? const [],
        );
        return FormField<List<String>>(
          initialValue: selected,
          validator: field.required
              ? (value) => value == null || value.isEmpty
                    ? 'Selecione pelo menos uma opção'
                    : null
              : null,
          builder: (state) => InputDecorator(
            decoration: decoration.copyWith(errorText: state.errorText),
            child: Column(
              children: [
                for (final option in field.options)
                  CheckboxListTile(
                    value: selected.contains(option),
                    title: Text(option),
                    contentPadding: EdgeInsets.zero,
                    onChanged: (checked) {
                      if (checked == true) {
                        selected.add(option);
                      } else {
                        selected.remove(option);
                      }
                      state.didChange(selected);
                      setState(() => _fieldValues[field.id] = selected);
                    },
                  ),
              ],
            ),
          ),
        );
    }
  }

  Future<bool> _confirmReplaceText() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Substituir o texto?'),
        content: const Text(
          'O texto atual do laudo será substituído pelo modelo escolhido.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Substituir'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _analyze() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final reportsController = context.read<ReportsController>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final sideBySide = Breakpoints.isExpanded(context);

    try {
      final report = await reportsController.analyze(
        title: _titleController.text.trim().isEmpty
            ? 'Laudo sem título'
            : _titleController.text,
        text: _formText(),
        client: _clientController.text,
      );
      if (sideBySide) {
        navigator.pop(report);
      } else {
        navigator.pushReplacement(
          MaterialPageRoute(
            builder: (_) => RequirePermission(
              permission: AppPermissions.reports,
              child: ReportDetailsScreen(report: report),
            ),
          ),
        );
      }
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Não foi possível analisar o laudo: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportsController = context.watch<ReportsController>();
    final currentStage = reportsController.currentStage;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Novo laudo'),
        actions: [
          PopupMenuButton<SampleReport>(
            tooltip: 'Carregar laudo de exemplo',
            icon: const Icon(Icons.library_books_outlined),
            enabled: currentStage == null,
            onSelected: _loadSample,
            itemBuilder: (context) => [
              for (final sample in sampleReports)
                PopupMenuItem(value: sample, child: Text(sample.title)),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ResponsiveListView(
          maxContentWidth: 800,
          children: [
            const _PrivacyNotice(),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: currentStage == null ? _useTemplate : null,
                icon: const Icon(Icons.article_outlined),
                label: const Text('Usar modelo de laudo'),
              ),
            ),
            if (_selectedTemplate?.isForm ?? false)
              for (final field in _selectedTemplate!.fields)
                KeyedSubtree(
                  key: ValueKey('$_formGeneration/${field.id}'),
                  child: _buildTemplateField(field),
                )
            else
              TextField(
                controller: _titleController,
                enabled: currentStage == null,
                decoration: const InputDecoration(
                  labelText: 'Título',
                  hintText: 'Ex.: Avaliação neuropsicológica – caso 12',
                  helperText: 'Evite incluir o nome do paciente no título.',
                ),
              ),
            _ClientField(
              controller: _clientController,
              focusNode: _clientFocusNode,
              clients: reportsController.clients,
              enabled: currentStage == null,
            ),
            TextField(
              controller: _textController,
              enabled: currentStage == null,
              minLines: 14,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                labelText: 'Texto do laudo ou prontuário',
                hintText: 'Use um modelo ou cole aqui o conteúdo do documento…',
                alignLabelWithHint: true,
              ),
            ),
            if (currentStage == null)
              ListenableBuilder(
                listenable: _textController,
                builder: (context, _) => FilledButton.icon(
                  onPressed: _formText().trim().isEmpty ? null : _analyze,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Analisar laudo'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                ),
              )
            else
              PipelineProgress(
                currentStage: currentStage,
                usesLanguageModel: reportsController.usesLanguageModel,
              ),
          ],
        ),
      ),
    );
  }
}

class _ClientField extends StatelessWidget {
  const _ClientField({
    required this.controller,
    required this.focusNode,
    required this.clients,
    required this.enabled,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final List<String> clients;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Autocomplete<String>(
      textEditingController: controller,
      focusNode: focusNode,
      optionsBuilder: (value) {
        final query = value.text.trim().toLowerCase();
        return clients.where(
          (client) =>
              client.toLowerCase().contains(query) &&
              client.toLowerCase() != query,
        );
      },
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
          TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            onSubmitted: (_) => onSubmitted(),
            decoration: const InputDecoration(
              labelText: 'Cliente',
              hintText: 'Ex.: Cliente 012 ou iniciais',
              helperText:
                  'Agrupa os laudos no painel. Prefira um código ou '
                  'iniciais ao nome completo.',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
    );
  }
}

class _PrivacyNotice extends StatelessWidget {
  const _PrivacyNotice();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListTile(
      leading: Icon(Icons.lock_outline, color: colors.primary),
      title: const Text('Processamento local e anonimizado'),
      subtitle: const Text(
        'Dados pessoais são substituídos por marcadores antes de qualquer '
        'análise. O texto original não é armazenado.',
      ),
      tileColor: colors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
