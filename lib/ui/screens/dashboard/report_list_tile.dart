import 'package:flutter/material.dart';

import '../../../models/analyzed_report.dart';
import '../../../models/semantic_analysis.dart';
import '../../formatters.dart';
import '../report_details/report_details_screen.dart';

class ReportListTile extends StatelessWidget {
  const ReportListTile({super.key, required this.report});

  final AnalyzedReport report;

  @override
  Widget build(BuildContext context) {
    final analysis = report.semanticAnalysis;
    final details = [
      formatDateTime(report.createdAt),
      analysis.engine.label,
      '${report.anonymization.totalOccurrences} dados anonimizados',
    ];

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        child: Icon(
          analysis.engine == AnalysisEngine.gemma
              ? Icons.auto_awesome
              : Icons.description_outlined,
        ),
      ),
      title: Text(report.title),
      subtitle: Text(details.join(' · ')),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ReportDetailsScreen(report: report)),
      ),
    );
  }
}
