import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/reports_controller.dart';
import '../../../models/analyzed_report.dart';
import '../../breakpoints.dart';
import '../auth/auth_gate.dart';
import '../dashboard/report_list_tile.dart';
import '../report_details/report_view.dart';
import '../shell/app_shell.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    super.key,
    required this.selectedReportId,
    required this.onSelect,
  });

  final String? selectedReportId;
  final ValueChanged<AnalyzedReport?> onSelect;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AnalyzedReport> _filter(List<AnalyzedReport> reports) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return reports;
    return [
      for (final report in reports)
        if ([
          report.title,
          ...report.semanticAnalysis.symptoms,
          ...report.semanticAnalysis.themes,
        ].any((text) => text.toLowerCase().contains(query)))
          report,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportsController>().reports;
    final shell = AppShell.of(context);
    final sideBySide = Breakpoints.isExpanded(context);

    final selected = !sideBySide || reports.isEmpty
        ? null
        : reports.firstWhere(
            (report) => report.id == widget.selectedReportId,
            orElse: () => reports.first,
          );

    final list = _ReportList(
      reports: _filter(reports),
      hasReports: reports.isNotEmpty,
      searchController: _searchController,
      onSearchChanged: () => setState(() {}),
      selected: selected,
      onTap: sideBySide ? widget.onSelect : shell.openReport,
      onNewReport: shell.startNewReport,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laudos'),
        actions: const [
          CloudSyncButton(),
          AccountMenuButton(),
          SizedBox(width: 8),
        ],
      ),
      body: !sideBySide
          ? list
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 360, child: list),
                const VerticalDivider(width: 1),
                Expanded(
                  child: selected == null
                      ? const _NoSelection()
                      : ReportView(
                          key: ValueKey(selected.id),
                          report: selected,
                          onDelete: () async {
                            if (await confirmDeleteReport(context, selected)) {
                              widget.onSelect(null);
                            }
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _ReportList extends StatelessWidget {
  const _ReportList({
    required this.reports,
    required this.hasReports,
    required this.searchController,
    required this.onSearchChanged,
    required this.selected,
    required this.onTap,
    required this.onNewReport,
  });

  final List<AnalyzedReport> reports;
  final bool hasReports;
  final TextEditingController searchController;
  final VoidCallback onSearchChanged;
  final AnalyzedReport? selected;
  final ValueChanged<AnalyzedReport> onTap;
  final VoidCallback onNewReport;

  @override
  Widget build(BuildContext context) {
    if (!hasReports) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              const Text('Nenhum laudo analisado ainda.'),
              FilledButton.icon(
                onPressed: onNewReport,
                icon: const Icon(Icons.add),
                label: const Text('Analisar um laudo'),
              ),
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: SearchBar(
                controller: searchController,
                hintText: 'Buscar por título, sintoma ou tema',
                leading: const Icon(Icons.search),
                elevation: const WidgetStatePropertyAll(0),
                onChanged: (_) => onSearchChanged(),
              ),
            ),
            Expanded(
              child: reports.isEmpty
                  ? const Center(child: Text('Nenhum laudo encontrado.'))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 96),
                      itemCount: reports.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (context, index) {
                        final report = reports[index];
                        return ReportListTile(
                          report: report,
                          selected: report.id == selected?.id,
                          onTap: () => onTap(report),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoSelection extends StatelessWidget {
  const _NoSelection();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          Icon(
            Icons.touch_app_outlined,
            size: 48,
            color: theme.colorScheme.outline,
          ),
          Text(
            'Selecione um laudo para ver o resultado',
            style: theme.textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}

class CloudSyncButton extends StatelessWidget {
  const CloudSyncButton({super.key});

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportsController>();
    if (!reports.canPublish) return const SizedBox.shrink();

    if (reports.isSyncing) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    final error = reports.syncError;
    return IconButton(
      tooltip: error ?? 'Sincronizar laudos publicados',
      onPressed: reports.loadPublished,
      icon: Icon(
        error != null ? Icons.cloud_off_outlined : Icons.cloud_sync_outlined,
        color: error != null ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }
}
