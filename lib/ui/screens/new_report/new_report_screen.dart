import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/reports_controller.dart';
import '../../../data/sample_reports.dart';
import '../../formatters.dart';
import '../../widgets/pipeline_progress.dart';
import '../../widgets/responsive_list_view.dart';
import '../report_details/report_details_screen.dart';
import 'template_picker_sheet.dart';

/// Where the professional writes (from a template) or pastes a report and
/// starts the analysis.
class NewReportScreen extends StatefulWidget {
  const NewReportScreen({super.key});

  @override
  State<NewReportScreen> createState() => _NewReportScreenState();
}

class _NewReportScreenState extends State<NewReportScreen> {
  final _titleController = TextEditingController();
  final _textController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _loadSample(SampleReport sample) {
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

    _textController.text = template.fill(today: formatDate(DateTime.now()));
    if (_titleController.text.trim().isEmpty) {
      _titleController.text = template.name;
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
    final reportsController = context.read<ReportsController>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final report = await reportsController.analyze(
        title: _titleController.text.trim().isEmpty
            ? 'Laudo sem título'
            : _titleController.text,
        text: _textController.text,
      );
      navigator.pushReplacement(
        MaterialPageRoute(builder: (_) => ReportDetailsScreen(report: report)),
      );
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
      body: ResponsiveListView(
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
          TextField(
            controller: _titleController,
            enabled: currentStage == null,
            decoration: const InputDecoration(
              labelText: 'Título',
              hintText: 'Ex.: Avaliação neuropsicológica – caso 12',
              helperText: 'Evite incluir o nome do paciente no título.',
            ),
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
                onPressed: _textController.text.trim().isEmpty
                    ? null
                    : _analyze,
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
