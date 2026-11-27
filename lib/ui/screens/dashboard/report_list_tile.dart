import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/reports_controller.dart';
import '../../../models/analyzed_report.dart';
import '../../formatters.dart';

class ReportListTile extends StatelessWidget {
  const ReportListTile({
    super.key,
    required this.report,
    required this.onTap,
    this.selected = false,
  });

  final AnalyzedReport report;
  final VoidCallback onTap;

  final bool selected;

  static const _maxSymptoms = 3;

  @override
  Widget build(BuildContext context) {
    final analysis = report.semanticAnalysis;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final symptoms = analysis.symptoms.take(_maxSymptoms).toList();
    final published = context.select<ReportsController, bool>(
      (reports) => reports.isPublished(report),
    );

    return ListTile(
      selected: selected,
      selectedTileColor: colors.secondaryContainer,
      selectedColor: colors.onSecondaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
        child: Icon(
          analysis.engine.usesLanguageModel
              ? Icons.auto_awesome
              : Icons.description_outlined,
        ),
      ),
      title: Text(report.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [?report.patient, formatDateTime(report.createdAt)].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (symptoms.isNotEmpty)
            Text(
              symptoms.join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.primary),
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (published)
            Tooltip(
              message: 'Publicado na nuvem',
              child: Icon(Icons.cloud_done_outlined, color: colors.primary),
            ),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: onTap,
    );
  }
}
