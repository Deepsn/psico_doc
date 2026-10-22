import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/reports_controller.dart';
import '../../../models/analyzed_report.dart';
import 'anonymized_text_tab.dart';
import 'privacy_tab.dart';
import 'structured_data_tab.dart';
import 'summary_tab.dart';

/// The result of an analysis, organized in tabs.
class ReportDetailsScreen extends StatelessWidget {
  const ReportDetailsScreen({super.key, required this.report});

  final AnalyzedReport report;

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir análise?'),
        content: const Text('Esta análise será removida do painel.'),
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

    if (confirmed == true && context.mounted) {
      context.read<ReportsController>().remove(report);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(report.title),
          actions: [
            IconButton(
              tooltip: 'Excluir análise',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context),
            ),
            const SizedBox(width: 8),
          ],
          bottom: const TabBar(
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
        ),
        body: TabBarView(
          children: [
            SummaryTab(report: report),
            StructuredDataTab(report: report),
            AnonymizedTextTab(report: report),
            PrivacyTab(report: report),
          ],
        ),
      ),
    );
  }
}
