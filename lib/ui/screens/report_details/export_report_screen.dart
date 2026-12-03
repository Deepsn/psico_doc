import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/gemma_model_controller.dart';
import '../../../controllers/patients_controller.dart';
import '../../../controllers/settings_controller.dart';
import '../../../controllers/templates_controller.dart';
import '../../../models/analyzed_report.dart';
import '../../../models/report_document.dart';
import '../../../models/report_template.dart';
import '../../../nlp/export/language_model_field_mapper.dart';
import '../../../nlp/export/patient_field_values.dart';
import '../../../nlp/export/report_document_builder.dart';
import '../../../nlp/export/report_field_mapper.dart';
import '../../../services/report_document_writer.dart';
import '../../widgets/responsive_list_view.dart';

class ExportReportScreen extends StatefulWidget {
  const ExportReportScreen({super.key, required this.report});

  final AnalyzedReport report;

  @override
  State<ExportReportScreen> createState() => _ExportReportScreenState();
}

class _ExportReportScreenState extends State<ExportReportScreen> {
  static const _analysisLayoutId = '';

  final _builder = const ReportDocumentBuilder();
  final _writer = const ReportDocumentWriter();
  late final _titleController = TextEditingController(
    text: widget.report.title,
  );
  final Map<String, TextEditingController> _fieldControllers = {};
  TemplateFieldValues _values = {};

  String _layoutId = _analysisLayoutId;
  ReportExportFormat _format = ReportExportFormat.pdf;
  bool _includeAnonymizedText = false;
  bool _isFilling = false;
  bool _isExporting = false;
  TemplateFillResult? _fillResult;
  int _fillGeneration = 0;

  @override
  void dispose() {
    _titleController.dispose();
    _disposeFieldControllers();
    super.dispose();
  }

  void _disposeFieldControllers() {
    for (final controller in _fieldControllers.values) {
      controller.dispose();
    }
    _fieldControllers.clear();
  }

  List<ReportTemplate> get _formTemplates => context
      .read<TemplatesController>()
      .templates
      .where((template) => template.isForm)
      .toList();

  ReportTemplate? get _template {
    for (final template in _formTemplates) {
      if (template.id == _layoutId) return template;
    }
    return null;
  }

  bool get _usesLanguageModel =>
      context.read<SettingsController>().settings.useLanguageModel &&
      context.read<GemmaModelController>().isReady;

  Future<void> _selectLayout(String? id) async {
    if (id == null || id == _layoutId) return;
    setState(() {
      _layoutId = id;
      _fillResult = null;
    });
    final template = _template;
    if (template == null) {
      _titleController.text = widget.report.title;
      return;
    }
    _titleController.text = template.name;
    await _fill(template);
  }

  Future<void> _fill(ReportTemplate template) async {
    final languageModel = context.read<GemmaModelController>();
    final filler = ReportTemplateFiller(
      languageModelMapper: _usesLanguageModel
          ? LanguageModelFieldMapper(languageModel.generator)
          : null,
    );

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isFilling = true);
    try {
      final result = await filler.fill(widget.report, template);
      if (!mounted || _layoutId != template.id) return;
      _disposeFieldControllers();
      setState(() {
        _fillResult = result;
        _values = {
          ...result.values,
          if (widget.report.patient case final patient?)
            ..._patientValues(template, patient),
        };
        _fillGeneration++;
      });
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Não foi possível preencher o modelo: $error')),
      );
    } finally {
      if (mounted) setState(() => _isFilling = false);
    }
  }

  TemplateFieldValues _patientValues(ReportTemplate template, String name) => {
    for (final field in template.fields)
      if (field.type == ReportFieldType.patient) field.id: name,
    ...patientFieldValues(
      template,
      patientName: name,
      record: context.read<PatientsController>().patientNamed(name),
      today: DateTime.now(),
    ),
  };

  void _selectPatient(ReportTemplate template, String name) {
    final values = _patientValues(template, name);
    setState(() {
      for (final MapEntry(key: id, value: value) in values.entries) {
        _values[id] = value;
        _fieldControllers[id]?.text = value;
      }
      _fillGeneration++;
    });
  }

  TextEditingController _controllerFor(ReportTemplateField field) {
    return _fieldControllers.putIfAbsent(
      field.id,
      () => TextEditingController(text: _values[field.id] ?? ''),
    );
  }

  ReportDocument _document() {
    final title = _titleController.text.trim().isEmpty
        ? widget.report.title
        : _titleController.text.trim();
    final template = _template;
    if (template == null) {
      return _builder.fromAnalysis(
        widget.report,
        title: title,
        includeAnonymizedText: _includeAnonymizedText,
      );
    }
    return _builder.fromTemplate(template, {
      ..._values,
      for (final MapEntry(key: id, value: controller)
          in _fieldControllers.entries)
        id: controller.text,
    }, title: title);
  }

  Future<void> _export() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isExporting = true);
    try {
      final document = _document();
      final bytes = await _writer.write(document, _format);
      final saved = await FilePicker.saveFile(
        dialogTitle: 'Salvar laudo',
        fileName: _writer.fileName(document.title, _format),
        bytes: bytes,
        mimeType: _format.mimeType,
      );
      if (saved != null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Laudo exportado')),
        );
      }
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Não foi possível exportar o laudo: $error')),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final templates = context
        .watch<TemplatesController>()
        .templates
        .where((template) => template.isForm)
        .toList();
    final template = _template;
    final busy = _isFilling || _isExporting;

    return Scaffold(
      appBar: AppBar(title: const Text('Exportar laudo')),
      body: ResponsiveListView(
        maxContentWidth: 800,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _layoutId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Modelo do documento'),
            items: [
              const DropdownMenuItem(
                value: _analysisLayoutId,
                child: Text('Resultado da análise'),
              ),
              for (final template in templates)
                DropdownMenuItem(
                  value: template.id,
                  child: Text(template.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: busy ? null : _selectLayout,
          ),
          TextField(
            controller: _titleController,
            enabled: !busy,
            decoration: const InputDecoration(labelText: 'Título do documento'),
          ),
          if (template == null)
            SwitchListTile(
              value: _includeAnonymizedText,
              onChanged: busy
                  ? null
                  : (value) => setState(() => _includeAnonymizedText = value),
              title: const Text('Incluir o texto anonimizado'),
              subtitle: const Text(
                'Acrescenta o laudo completo, com os marcadores no lugar dos '
                'dados pessoais.',
              ),
              contentPadding: EdgeInsets.zero,
            )
          else
            ..._templateSection(template),
          SegmentedButton<ReportExportFormat>(
            segments: [
              for (final format in ReportExportFormat.values)
                ButtonSegment(value: format, label: Text(format.label)),
            ],
            selected: {_format},
            onSelectionChanged: busy
                ? null
                : (selection) => setState(() => _format = selection.single),
          ),
          FilledButton.icon(
            onPressed: busy ? null : _export,
            icon: _isExporting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.file_download_outlined),
            label: Text(_isExporting ? 'Exportando…' : 'Exportar'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 18),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _templateSection(ReportTemplate template) {
    if (_isFilling) {
      return [
        _FillNotice(
          icon: Icons.auto_awesome,
          message: 'Preenchendo o modelo de IA...',
          showProgress: true,
        ),
      ];
    }
    final result = _fillResult;
    return [
      _FillNotice(
        icon: result?.usedLanguageModel ?? false
            ? Icons.auto_awesome
            : Icons.rule,
        message:
            result?.notice ??
            (result?.usedLanguageModel ?? false
                ? 'Campos preenchidos pela IA a partir do texto anonimizado. '
                      'Revise cada campo antes de exportar.'
                : 'Campos preenchidos a partir da estrutura do laudo, sem IA. '
                      'Revise e complete antes de exportar.'),
        action: TextButton.icon(
          onPressed: () => _fill(template),
          icon: const Icon(Icons.refresh),
          label: const Text('Preencher novamente'),
        ),
      ),
      for (final field in template.fields)
        KeyedSubtree(
          key: ValueKey('${field.id}-$_fillGeneration'),
          child: _buildField(template, field),
        ),
    ];
  }

  Widget _buildField(ReportTemplate template, ReportTemplateField field) {
    final decoration = InputDecoration(labelText: field.label);
    switch (field.type) {
      case ReportFieldType.patient:
        final value = _values[field.id] ?? '';
        final names = {
          for (final patient in context.watch<PatientsController>().patients)
            patient.name,
          if (value.isNotEmpty) value,
        }.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
        return DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: decoration.copyWith(
            prefixIcon: const Icon(Icons.person_outline),
          ),
          items: [
            const DropdownMenuItem(value: '', child: Text('Não informado')),
            for (final name in names)
              DropdownMenuItem(
                value: name,
                child: Text(name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (name) => _selectPatient(template, name ?? ''),
        );
      case ReportFieldType.text || ReportFieldType.date:
        return TextField(
          controller: _controllerFor(field),
          decoration: decoration,
        );
      case ReportFieldType.multiline:
        return TextField(
          controller: _controllerFor(field),
          minLines: 3,
          maxLines: 12,
          decoration: decoration.copyWith(alignLabelWithHint: true),
        );
      case ReportFieldType.dropdown || ReportFieldType.singleChoice:
        final value = _values[field.id] ?? '';
        return DropdownButtonFormField<String>(
          initialValue: field.options.contains(value) ? value : '',
          isExpanded: true,
          decoration: decoration,
          items: [
            const DropdownMenuItem(value: '', child: Text('Não informado')),
            for (final option in field.options)
              DropdownMenuItem(value: option, child: Text(option)),
          ],
          onChanged: (value) => setState(() => _values[field.id] = value ?? ''),
        );
      case ReportFieldType.multiChoice:
        final selected = selectedOptions(field, _values[field.id] ?? '');
        return InputDecorator(
          decoration: decoration,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in field.options)
                FilterChip(
                  label: Text(option),
                  selected: selected.contains(option),
                  onSelected: (checked) => setState(() {
                    final options = [
                      for (final candidate in field.options)
                        if (candidate == option
                            ? checked
                            : selected.contains(candidate))
                          candidate,
                    ];
                    _values[field.id] = options.join(', ');
                  }),
                ),
            ],
          ),
        );
    }
  }
}

class _FillNotice extends StatelessWidget {
  const _FillNotice({
    required this.icon,
    required this.message,
    this.action,
    this.showProgress = false,
  });

  final IconData icon;
  final String message;
  final Widget? action;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              if (showProgress)
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(icon, color: colors.onSecondaryContainer),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: colors.onSecondaryContainer),
                ),
              ),
            ],
          ),
          ?action,
        ],
      ),
    );
  }
}
