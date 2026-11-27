import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../controllers/report_shares_controller.dart';
import '../../../controllers/reports_controller.dart';
import '../../../models/analyzed_report.dart';
import '../../formatters.dart';
import 'anonymized_text_tab.dart';
import 'export_report_screen.dart';
import 'privacy_tab.dart';
import 'share_report_sheet.dart';
import 'structured_data_tab.dart';
import 'summary_tab.dart';

Future<bool> confirmDeleteReport(
  BuildContext context,
  AnalyzedReport report,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Excluir análise?'),
      content: const Text(
        'Esta análise será removida do painel e os links compartilhados '
        'com o paciente serão revogados.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Excluir'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  final shares = context.read<ReportSharesController>();
  final error = await context.read<ReportsController>().remove(report);
  final shareError = error == null ? await shares.revokeAllFor(report) : null;
  if ((error ?? shareError) case final message? when context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
  return error == null;
}

Future<void> confirmPublishReport(
  BuildContext context,
  AnalyzedReport report,
) async {
  final reports = context.read<ReportsController>();
  final republishing = reports.isPublished(report);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(republishing ? 'Atualizar na nuvem?' : 'Publicar na nuvem?'),
      content: const Text(
        'Apenas o texto anonimizado e os resultados da análise serão '
        'enviados para a sua conta. O texto original não sai do dispositivo.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(republishing ? 'Atualizar' : 'Publicar'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final error = await reports.publish(report);
  if (!context.mounted) return;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(error ?? 'Laudo publicado na nuvem')));
}

String reportFeedbackAsText(AnalyzedReport report) {
  final analysis = report.semanticAnalysis;
  return [
    report.title,
    '',
    'Resumo',
    analysis.summary,
    if (analysis.keyPoints.isNotEmpty) ...[
      '',
      'Pontos-chave',
      for (final point in analysis.keyPoints) '- $point',
    ],
    if (analysis.symptoms.isNotEmpty) ...[
      '',
      'Sintomas e queixas: ${analysis.symptoms.join(', ')}',
    ],
    if (analysis.themes.isNotEmpty) ...[
      '',
      'Temas relevantes: ${analysis.themes.join(', ')}',
    ],
  ].join('\n');
}

class ReportView extends StatelessWidget {
  const ReportView({
    super.key,
    required this.report,
    this.showTitle = true,
    this.onDelete,
  });

  final AnalyzedReport report;

  final bool showTitle;

  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ReportHeader(
            report: report,
            showTitle: showTitle,
            onDelete: onDelete,
          ),
          const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(icon: Icon(Icons.summarize_outlined), text: 'Resumo'),
              Tab(
                icon: Icon(Icons.table_chart_outlined),
                text: 'Dados estruturados',
              ),
              Tab(
                icon: Icon(Icons.description_outlined),
                text: 'Texto anonimizado',
              ),
              Tab(icon: Icon(Icons.shield_outlined), text: 'Privacidade'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                SummaryTab(report: report),
                StructuredDataTab(report: report),
                AnonymizedTextTab(report: report),
                PrivacyTab(report: report),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportHeader extends StatelessWidget {
  const _ReportHeader({
    required this.report,
    required this.showTitle,
    required this.onDelete,
  });

  final AnalyzedReport report;
  final bool showTitle;
  final VoidCallback? onDelete;

  Future<void> _copyFeedback(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: reportFeedbackAsText(report)));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Resultado copiado para a área de transferência'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final data = report.structuredData;
    final sessionCount = data.sessionCount;
    final testCount = data.tests.length;
    final symptomCount = report.semanticAnalysis.symptoms.length;
    final period = formatPeriod(data.dates.map((date) => date.date));
    final reports = context.watch<ReportsController>();
    final canShare = context.watch<ReportSharesController>().canShare;

    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.tonalIcon(
          onPressed: () => _copyFeedback(context),
          icon: const Icon(Icons.copy_all_outlined),
          label: const Text('Copiar resultado'),
        ),
        FilledButton.tonalIcon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ExportReportScreen(report: report),
            ),
          ),
          icon: const Icon(Icons.file_download_outlined),
          label: const Text('Exportar'),
        ),
        if (canShare)
          FilledButton.tonalIcon(
            onPressed: () => showShareReportSheet(context, report),
            icon: const Icon(Icons.share_outlined),
            label: const Text('Compartilhar'),
          ),
        if (reports.canPublish) _PublishButton(report: report),
        if (onDelete case final onDelete?)
          OutlinedButton.icon(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Excluir'),
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showTitle)
                    Text(report.title, style: theme.textTheme.headlineSmall),
                  Text(
                    [
                      ?report.patient,
                      'Analisado em ${formatDateTime(report.createdAt)}',
                    ].join(' · '),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              actions,
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (data.age case final age?)
                _MetaPill(icon: Icons.person_outline, label: 'Idade: $age'),
              if (sessionCount != null)
                _MetaPill(
                  icon: Icons.groups_outlined,
                  label: formatCount(sessionCount, 'sessão', 'sessões'),
                ),
              if (testCount > 0)
                _MetaPill(
                  icon: Icons.assignment_outlined,
                  label: formatCount(
                    testCount,
                    'teste aplicado',
                    'testes aplicados',
                  ),
                ),
              if (symptomCount > 0)
                _MetaPill(
                  icon: Icons.monitor_heart_outlined,
                  label: formatCount(
                    symptomCount,
                    'sintoma identificado',
                    'sintomas identificados',
                  ),
                ),
              if (period != null)
                _MetaPill(
                  icon: Icons.date_range_outlined,
                  label: 'Período: $period',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PublishButton extends StatelessWidget {
  const _PublishButton({required this.report});

  final AnalyzedReport report;

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportsController>();

    if (reports.isPublishing(report)) {
      return OutlinedButton.icon(
        onPressed: null,
        icon: const SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        label: const Text('Publicando…'),
      );
    }

    final published = reports.isPublished(report);
    return OutlinedButton.icon(
      onPressed: () => confirmPublishReport(context, report),
      icon: Icon(
        published ? Icons.cloud_done_outlined : Icons.cloud_upload_outlined,
      ),
      label: Text(published ? 'Atualizar na nuvem' : 'Publicar na nuvem'),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          Text(label, style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }
}
