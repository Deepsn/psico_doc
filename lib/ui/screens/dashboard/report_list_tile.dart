import 'package:flutter/material.dart';

import '../../../models/analyzed_report.dart';
import '../../../models/semantic_analysis.dart';
import '../../formatters.dart';

/// A report in a list: title, date, engine and its main symptoms.
class ReportListTile extends StatelessWidget {
  const ReportListTile({
    super.key,
    required this.report,
    required this.onTap,
    this.selected = false,
  });

  final AnalyzedReport report;
  final VoidCallback onTap;

  /// Highlights the report currently shown next to the list.
  final bool selected;

  static const _maxSymptoms = 3;

  @override
  Widget build(BuildContext context) {
    final analysis = report.semanticAnalysis;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final symptoms = analysis.symptoms.take(_maxSymptoms).toList();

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
          analysis.engine == AnalysisEngine.gemma
              ? Icons.auto_awesome
              : Icons.description_outlined,
        ),
      ),
      title: Text(report.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(formatDateTime(report.createdAt)),
          if (symptoms.isNotEmpty)
            Text(
              symptoms.join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.primary),
            ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
