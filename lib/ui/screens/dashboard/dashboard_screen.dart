import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/reports_controller.dart';
import '../../../models/dashboard_summary.dart';
import '../../formatters.dart';
import '../../widgets/frequency_bars.dart';
import '../../widgets/language_model_status_chip.dart';
import '../../widgets/responsive_list_view.dart';
import '../../widgets/section_card.dart';
import '../../widgets/stat_card.dart';
import '../new_report/new_report_screen.dart';
import '../settings/settings_screen.dart';
import 'report_list_tile.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reportsController = context.watch<ReportsController>();
    final reports = reportsController.reports;
    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.psychology_outlined),
            SizedBox(width: 8),
            Flexible(
              child: Text('PsicoSíntese', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          LanguageModelStatusChip(
            compact: isNarrow,
            onPressed: () => _openSettings(context),
          ),
          IconButton(
            tooltip: 'Configurações',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _openSettings(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openNewReport(context),
        icon: const Icon(Icons.add),
        label: const Text('Novo laudo'),
      ),
      body: reports.isEmpty
          ? _EmptyDashboard(onNewReport: () => _openNewReport(context))
          : ResponsiveListView(
              children: [
                _Indicators(summary: reportsController.summary),
                _Insights(summary: reportsController.summary),
                SectionCard(
                  title: 'Laudos analisados',
                  icon: Icons.folder_open_outlined,
                  child: Column(
                    children: [
                      for (final report in reports)
                        ReportListTile(report: report),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  void _openNewReport(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const NewReportScreen()));
  }

  void _openSettings(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
  }
}

class _EmptyDashboard extends StatelessWidget {
  const _EmptyDashboard({required this.onNewReport});

  final VoidCallback onNewReport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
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
                'anonimizar dados pessoais, extrair informações estruturadas '
                'e gerar um resumo.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onNewReport,
                icon: const Icon(Icons.add),
                label: const Text('Analisar primeiro laudo'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The four headline numbers, in a grid that adapts to the screen width.
class _Indicators extends StatelessWidget {
  const _Indicators({required this.summary});

  final DashboardSummary summary;

  static const _spacing = 12.0;

  @override
  Widget build(BuildContext context) {
    final cards = [
      StatCard(
        icon: Icons.description_outlined,
        value: '${summary.reportCount}',
        label: 'Laudos analisados',
      ),
      StatCard(
        icon: Icons.shield_outlined,
        value: '${summary.anonymizedItemCount}',
        label: 'Dados anonimizados',
        tooltip: 'Ocorrências de dados pessoais substituídas por marcadores',
      ),
      StatCard(
        icon: Icons.assignment_outlined,
        value: '${summary.testCount}',
        label: 'Testes identificados',
        tooltip: 'Testes psicológicos encontrados nos laudos',
      ),
      StatCard(
        icon: Icons.timer_outlined,
        value: formatDuration(summary.readingTimeSaved),
        label: 'Leitura poupada',
        tooltip:
            'Estimativa: palavras dos laudos menos palavras dos resumos, '
            'a 200 palavras por minuto',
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

/// Most frequent symptoms and themes, side by side on wide screens.
class _Insights extends StatelessWidget {
  const _Insights({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final symptoms = SectionCard(
      title: 'Sintomas mais frequentes',
      icon: Icons.monitor_heart_outlined,
      child: FrequencyBars(
        entries: summary.topSymptoms,
        total: summary.reportCount,
        emptyMessage: 'Nenhum sintoma identificado ainda.',
      ),
    );
    final themes = SectionCard(
      title: 'Temas recorrentes',
      icon: Icons.topic_outlined,
      child: FrequencyBars(
        entries: summary.topThemes,
        total: summary.reportCount,
        emptyMessage: 'Nenhum tema identificado ainda.',
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 700) {
          return Column(
            children: [symptoms, const SizedBox(height: 16), themes],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: symptoms),
              const SizedBox(width: 16),
              Expanded(child: themes),
            ],
          ),
        );
      },
    );
  }
}
