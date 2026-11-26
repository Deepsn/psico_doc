import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/reports_controller.dart';
import '../../../models/analyzed_report.dart';
import '../../../models/client_filter.dart';
import '../../../models/dashboard_summary.dart';
import '../../breakpoints.dart';
import '../../formatters.dart';
import '../../widgets/frequency_bars.dart';
import '../../widgets/language_model_status_chip.dart';
import '../../widgets/responsive_columns.dart';
import '../../widgets/responsive_list_view.dart';
import '../../widgets/section_card.dart';
import '../../widgets/stat_card.dart';
import '../auth/auth_gate.dart';
import '../shell/app_shell.dart';
import 'report_list_tile.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static const _recentReportCount = 5;

  @override
  Widget build(BuildContext context) {
    final reportsController = context.watch<ReportsController>();
    final reports = reportsController.scopedReports;
    final summary = reportsController.scopedSummary;
    final clientFilter = reportsController.clientFilter;
    final shell = AppShell.of(context);
    final isCompact = Breakpoints.isCompact(context);

    return Scaffold(
      appBar: AppBar(
        title: isCompact
            ? Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      'assets/images/logo.jpeg',
                      width: 32,
                      height: 32,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Flexible(
                    child: Text('PsicoDoc', overflow: TextOverflow.ellipsis),
                  ),
                ],
              )
            : const Text('Painel'),
        actions: [
          LanguageModelStatusChip(
            compact: isCompact,
            onPressed: () => shell.goTo(ShellDestination.settings),
          ),
          const SizedBox(width: 8),
          const AccountMenuButton(),
          const SizedBox(width: 8),
        ],
      ),
      body: reports.isEmpty
          ? _EmptyDashboard(onNewReport: shell.startNewReport)
          : ResponsiveListView(
              maxContentWidth: 1280,
              children: [
                _Welcome(
                  summary: summary,
                  clientFilter: clientFilter,
                  onNewReport: shell.startNewReport,
                  onShowAll: () => shell.goTo(ShellDestination.reports),
                ),
                _ClientSelector(
                  clients: reportsController.clients,
                  selected: clientFilter,
                  hasReportsWithoutClient:
                      reportsController.hasReportsWithoutClient,
                  reportCountFor: reportsController.reportCountFor,
                  onSelected: reportsController.selectClient,
                ),
                _Indicators(summary: summary),
                ResponsiveColumns(
                  breakpoint: 900,
                  primary: [
                    _LatestResult(
                      report: reports.first,
                      onOpen: () => shell.openReport(reports.first),
                    ),
                    SectionCard(
                      title: 'Laudos recentes',
                      icon: Icons.history,
                      trailing: TextButton(
                        onPressed: () => shell.goTo(ShellDestination.reports),
                        child: const Text('Ver todos'),
                      ),
                      child: Column(
                        children: [
                          for (final report in reports.take(_recentReportCount))
                            ReportListTile(
                              report: report,
                              onTap: () => shell.openReport(report),
                            ),
                        ],
                      ),
                    ),
                  ],
                  secondary: [
                    SectionCard(
                      title: 'Sintomas mais frequentes',
                      icon: Icons.monitor_heart_outlined,
                      child: FrequencyBars(
                        entries: summary.topSymptoms,
                        total: summary.reportCount,
                        emptyMessage: 'Nenhum sintoma identificado ainda.',
                      ),
                    ),
                    SectionCard(
                      title: 'Temas recorrentes',
                      icon: Icons.topic_outlined,
                      child: FrequencyBars(
                        entries: summary.topThemes,
                        total: summary.reportCount,
                        emptyMessage: 'Nenhum tema identificado ainda.',
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({
    required this.summary,
    required this.clientFilter,
    required this.onNewReport,
    required this.onShowAll,
  });

  final DashboardSummary summary;
  final ClientFilter clientFilter;
  final VoidCallback onNewReport;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = summary.reportCount;
    final scope = switch (clientFilter) {
      AllClients() => null,
      WithoutClient() => 'Sem cliente',
      SingleClient(:final client) => client,
    };

    return Wrap(
      spacing: 16,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Bem-vindo(a) de volta', style: theme.textTheme.headlineSmall),
            Text(
              [
                formatDate(DateTime.now()),
                ?scope,
                '$count ${count == 1 ? 'laudo analisado' : 'laudos analisados'}',
              ].join(' · '),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: onShowAll,
              icon: const Icon(Icons.folder_open_outlined),
              label: const Text('Ver laudos'),
            ),
            FilledButton.icon(
              onPressed: onNewReport,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Analisar novo laudo'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ClientSelector extends StatefulWidget {
  const _ClientSelector({
    required this.clients,
    required this.selected,
    required this.hasReportsWithoutClient,
    required this.reportCountFor,
    required this.onSelected,
  });

  final List<String> clients;
  final ClientFilter selected;
  final bool hasReportsWithoutClient;
  final int Function(ClientFilter filter) reportCountFor;
  final ValueChanged<ClientFilter> onSelected;

  @override
  State<_ClientSelector> createState() => _ClientSelectorState();
}

class _ClientSelectorState extends State<_ClientSelector> {
  static const _searchThreshold = 8;

  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> get _visibleClients {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return widget.clients;
    return [
      for (final client in widget.clients)
        if (client.toLowerCase().contains(query) ||
            widget.selected == ClientFilter.single(client))
          client,
    ];
  }

  Widget _chip(ClientFilter filter, String label, {IconData? icon}) {
    final selected = widget.selected == filter;
    return ChoiceChip(
      avatar: icon == null ? null : Icon(icon, size: 18),
      label: Text('$label (${widget.reportCountFor(filter)})'),
      selected: selected,
      showCheckmark: icon == null,
      onSelected: (_) =>
          widget.onSelected(selected ? const ClientFilter.all() : filter),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clients = widget.clients;
    final visibleClients = _visibleClients;

    return SectionCard(
      title: 'Clientes',
      icon: Icons.people_alt_outlined,
      trailing: widget.selected is AllClients
          ? null
          : TextButton(
              onPressed: () => widget.onSelected(const ClientFilter.all()),
              child: const Text('Limpar filtro'),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (clients.isEmpty)
            Text(
              'Informe o cliente ao analisar um laudo para ver o painel de '
              'cada cliente separadamente.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          if (clients.length > _searchThreshold)
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Buscar cliente',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          if (clients.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip(
                  const ClientFilter.all(),
                  'Todos',
                  icon: Icons.groups_outlined,
                ),
                for (final client in visibleClients)
                  _chip(ClientFilter.single(client), client),
                if (widget.hasReportsWithoutClient)
                  _chip(
                    const ClientFilter.withoutClient(),
                    'Sem cliente',
                    icon: Icons.person_off_outlined,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _LatestResult extends StatelessWidget {
  const _LatestResult({required this.report, required this.onOpen});

  final AnalyzedReport report;
  final VoidCallback onOpen;

  static const _maxSymptoms = 5;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final analysis = report.semanticAnalysis;

    return Card(
      color: colors.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Row(
              spacing: 10,
              children: [
                Icon(Icons.mark_chat_read_outlined, color: colors.primary),
                Expanded(
                  child: Text(
                    'Último resultado',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ),
                Text(
                  formatDateTime(report.createdAt),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ],
            ),
            Text(
              report.title,
              style: theme.textTheme.titleLarge?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
            Text(
              analysis.summary,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onPrimaryContainer,
                height: 1.5,
              ),
            ),
            if (analysis.symptoms.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final symptom in analysis.symptoms.take(_maxSymptoms))
                    Chip(
                      label: Text(symptom),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: colors.surface,
                      side: BorderSide.none,
                    ),
                ],
              ),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Ver resultado completo'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyDashboard extends StatelessWidget {
  const _EmptyDashboard({required this.onNewReport});

  final VoidCallback onNewReport;

  static const _steps = [
    (
      Icons.edit_note,
      'Escreva ou cole',
      'Use um modelo de laudo ou cole o texto de um documento.',
    ),
    (
      Icons.shield_outlined,
      'Privacidade',
      'Nomes, documentos e contatos do paciente são ocultados antes da '
          'análise.',
    ),
    (
      Icons.summarize_outlined,
      'Resultado',
      'Resumo, pontos-chave, sintomas, temas e testes em um só lugar.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.description_outlined,
                size: 72,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Nenhum laudo analisado',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Cole o texto de um laudo ou prontuário psicológico para '
                'obter um resumo com sintomas, testes aplicados e datas '
                'importantes, com os dados pessoais do paciente protegidos.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onNewReport,
                icon: const Icon(Icons.add),
                label: const Text('Analisar primeiro laudo'),
              ),
              const SizedBox(height: 32),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                alignment: WrapAlignment.center,
                children: [
                  for (final (index, (icon, title, description))
                      in _steps.indexed)
                    SizedBox(
                      width: 260,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              Icon(icon, color: theme.colorScheme.primary),
                              Text(
                                '${index + 1}. $title',
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                description,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Indicators extends StatelessWidget {
  const _Indicators({required this.summary});

  final DashboardSummary summary;

  static const _spacing = 16.0;

  @override
  Widget build(BuildContext context) {
    final cards = [
      StatCard(
        icon: Icons.description_outlined,
        value: '${summary.reportCount}',
        label: 'Laudos analisados',
      ),
      StatCard(
        icon: Icons.event_available_outlined,
        value: '${summary.recentReportCount}',
        label: 'Nos últimos 7 dias',
        tooltip: 'Laudos analisados na última semana',
      ),
      StatCard(
        icon: Icons.groups_outlined,
        value: '${summary.sessionCount}',
        label: 'Sessões registradas',
        tooltip: 'Total de sessões de atendimento citadas nos laudos',
      ),
      StatCard(
        icon: Icons.assignment_outlined,
        value: '${summary.testCount}',
        label: 'Testes aplicados',
        tooltip: 'Testes psicológicos citados nos laudos',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = switch (constraints.maxWidth) {
          > 860 => 4,
          > 420 => 2,
          _ => 1,
        };
        final cardWidth =
            (constraints.maxWidth - _spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: _spacing,
          runSpacing: _spacing,
          children: [
            for (final card in cards) SizedBox(width: cardWidth, child: card),
          ],
        );
      },
    );
  }
}
