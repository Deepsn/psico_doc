import 'package:flutter/material.dart';

import '../../../models/analyzed_report.dart';
import 'report_view.dart';

/// The result of an analysis as a full page, used on narrow windows.
class ReportDetailsScreen extends StatelessWidget {
  const ReportDetailsScreen({super.key, required this.report});

  final AnalyzedReport report;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(report.title)),
      body: ReportView(
        report: report,
        showTitle: false,
        onDelete: () async {
          if (await confirmDeleteReport(context, report) && context.mounted) {
            Navigator.of(context).pop();
          }
        },
      ),
    );
  }
}
