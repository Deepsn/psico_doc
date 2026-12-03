import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../controllers/report_shares_controller.dart';
import '../../../controllers/reports_controller.dart';
import '../../../models/analyzed_report.dart';
import '../../breakpoints.dart';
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

  static const _tabs = [
    (Icons.summarize_outlined, 'Resumo'),
    (Icons.table_chart_outlined, 'Dados estruturados'),
    (Icons.description_outlined, 'Texto anonimizado'),
    (Icons.shield_outlined, 'Privacidade'),
  ];

  @override
  Widget build(BuildContext context) {
    final showTabIcons = !Breakpoints.isCompact(context);

    return DefaultTabController(
      length: 4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    dividerHeight: 0,
                    tabs: [
                      for (final (icon, label) in _tabs)
                        Tab(
                          icon: showTabIcons ? Icon(icon) : null,
                          text: label,
                        ),
                    ],
                  ),
                ),
                _ReportActions(report: report, onDelete: onDelete),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                SummaryTab(
                  report: report,
                  header: _ReportTitle(report: report, showTitle: showTitle),
                ),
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

class _ReportTitle extends StatelessWidget {
  const _ReportTitle({required this.report, required this.showTitle});

  final AnalyzedReport report;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reports = context.watch<ReportsController>();
    final shares = context.watch<ReportSharesController>();
    final now = DateTime.now();
    final activeShareCount = shares
        .sharesFor(report)
        .where((share) => !share.isExpired(now))
        .length;
    final hiddenDataCount = report.anonymization.entities.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showTitle)
              Text(report.title, style: theme.textTheme.titleLarge),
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
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (reports.canPublish)
              if (reports.isPublishing(report))
                const _StatusBadge(
                  icon: Icons.cloud_sync_outlined,
                  label: 'Publicando…',
                )
              else if (reports.isPublished(report))
                _StatusBadge(
                  icon: Icons.cloud_done_outlined,
                  label: 'Na nuvem',
                  background: colors.primaryContainer,
                  foreground: colors.onPrimaryContainer,
                )
              else
                const _StatusBadge(
                  icon: Icons.cloud_off_outlined,
                  label: 'Apenas neste dispositivo',
                ),
            if (activeShareCount > 0)
              _StatusBadge(
                icon: Icons.link,
                label: formatCount(
                  activeShareCount,
                  'link ativo',
                  'links ativos',
                ),
                background: colors.tertiaryContainer,
                foreground: colors.onTertiaryContainer,
              ),
            _StatusBadge(
              icon: Icons.shield_outlined,
              label: hiddenDataCount == 0
                  ? 'Nenhum dado pessoal encontrado'
                  : formatCount(
                      hiddenDataCount,
                      'dado pessoal ocultado',
                      'dados pessoais ocultados',
                    ),
            ),
            if (report.semanticAnalysis.notice != null)
              _StatusBadge(
                icon: Icons.warning_amber_rounded,
                label: 'Análise com ressalvas',
                background: colors.errorContainer,
                foreground: colors.onErrorContainer,
              ),
          ],
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.icon,
    required this.label,
    this.background,
    this.foreground,
  });

  final IconData icon;
  final String label;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = this.foreground ?? theme.colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background ?? theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(icon, size: 16, color: foreground),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}

typedef _ReportAction = ({
  IconData icon,
  String label,
  VoidCallback? onPressed,
  bool busy,
});

class _ReportActions extends StatelessWidget {
  const _ReportActions({required this.report, required this.onDelete});

  final AnalyzedReport report;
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

  List<_ReportAction> _actions(BuildContext context) {
    final reports = context.watch<ReportsController>();
    final canShare = context.watch<ReportSharesController>().canShare;
    final published = reports.isPublished(report);
    final publishing = reports.isPublishing(report);

    return [
      (
        icon: Icons.copy_all_outlined,
        label: 'Copiar resultado',
        onPressed: () => _copyFeedback(context),
        busy: false,
      ),
      (
        icon: Icons.file_download_outlined,
        label: 'Exportar',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ExportReportScreen(report: report)),
        ),
        busy: false,
      ),
      if (canShare)
        (
          icon: Icons.share_outlined,
          label: 'Compartilhar',
          onPressed: () => showShareReportSheet(context, report),
          busy: false,
        ),
      if (reports.canPublish)
        (
          icon: published
              ? Icons.cloud_done_outlined
              : Icons.cloud_upload_outlined,
          label: publishing
              ? 'Publicando…'
              : published
              ? 'Atualizar na nuvem'
              : 'Publicar na nuvem',
          onPressed: publishing
              ? null
              : () => confirmPublishReport(context, report),
          busy: publishing,
        ),
      if (onDelete case final onDelete?)
        (
          icon: Icons.delete_outline,
          label: 'Excluir',
          onPressed: onDelete,
          busy: false,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final actions = _actions(context);

    if (Breakpoints.isCompact(context)) {
      return PopupMenuButton<_ReportAction>(
        tooltip: 'Ações do laudo',
        icon: const Icon(Icons.more_vert),
        onSelected: (action) => action.onPressed?.call(),
        itemBuilder: (context) => [
          for (final action in actions)
            PopupMenuItem(
              value: action,
              enabled: action.onPressed != null,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: _ActionIcon(action),
                title: Text(action.label),
              ),
            ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final action in actions)
            IconButton(
              tooltip: action.label,
              onPressed: action.onPressed,
              icon: _ActionIcon(action),
            ),
        ],
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon(this.action);

  final _ReportAction action;

  @override
  Widget build(BuildContext context) {
    if (!action.busy) return Icon(action.icon);
    return const SizedBox.square(
      dimension: 18,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }
}
