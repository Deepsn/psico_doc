import 'package:flutter/material.dart';

import '../../../models/analyzed_report.dart';
import '../../../models/structured_data.dart';
import '../../formatters.dart';
import '../../widgets/responsive_columns.dart';
import '../../widgets/responsive_list_view.dart';
import '../../widgets/section_card.dart';

class StructuredDataTab extends StatelessWidget {
  const StructuredDataTab({super.key, required this.report});

  final AnalyzedReport report;

  @override
  Widget build(BuildContext context) {
    final data = report.structuredData;

    return ResponsiveListView(
      maxContentWidth: 1200,
      children: [
        ResponsiveColumns(
          primaryFlex: 1,
          secondaryFlex: 1,
          primary: [
            SectionCard(
              title: 'Informações gerais',
              icon: Icons.info_outline,
              child: Wrap(
                spacing: 32,
                runSpacing: 16,
                children: [
                  _InfoItem(label: 'Idade', value: data.age ?? '—'),
                  _InfoItem(
                    label: 'Sessões registradas',
                    value: data.sessionCount?.toString() ?? '—',
                  ),
                  _InfoItem(
                    label: 'Testes aplicados',
                    value: '${data.tests.length}',
                  ),
                  _InfoItem(
                    label: 'Período',
                    value:
                        formatPeriod(data.dates.map((date) => date.date)) ??
                        '—',
                  ),
                ],
              ),
            ),
            SectionCard(
              title: 'Testes psicológicos',
              icon: Icons.assignment_outlined,
              child: data.tests.isEmpty
                  ? const Text('Nenhum teste psicológico identificado.')
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final test in data.tests)
                          _TestResultTile(test: test),
                      ],
                    ),
            ),
          ],
          secondary: [
            SectionCard(
              title: 'Linha do tempo',
              icon: Icons.timeline,
              child: data.dates.isEmpty
                  ? const Text('Nenhuma data identificada.')
                  : Column(
                      children: [
                        for (final date in data.dates)
                          _TimelineEntry(date: date),
                      ],
                    ),
            ),
          ],
        ),
        SectionCard(
          title: 'Seções do documento',
          icon: Icons.segment,
          child: Column(
            children: [
              for (final section in data.sections)
                ExpansionTile(
                  title: Text(section.title),
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 12),
                  expandedAlignment: Alignment.topLeft,
                  children: [SelectableText(section.content)],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(value, style: theme.textTheme.titleMedium),
      ],
    );
  }
}

class _TestResultTile extends StatelessWidget {
  const _TestResultTile({required this.test});

  final PsychTestResult test;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final results = [?test.score, ?test.classification];

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(test.name, style: theme.textTheme.titleSmall),
              Text(test.fullName, style: theme.textTheme.bodySmall),
            ],
          ),
          if (results.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final result in results)
                  Chip(
                    label: Text(result),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          Text(
            '“${test.context}”',
            style: theme.textTheme.bodySmall?.copyWith(
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({required this.date});

  final ExtractedDate date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.event, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          SizedBox(
            width: 92,
            child: Text(
              formatDate(date.date),
              style: theme.textTheme.titleSmall,
            ),
          ),
          Expanded(child: Text(date.context)),
        ],
      ),
    );
  }
}
