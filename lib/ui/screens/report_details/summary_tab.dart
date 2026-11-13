import 'package:flutter/material.dart';

import '../../../models/analyzed_report.dart';
import '../../formatters.dart';
import '../../widgets/ai_disclaimer_banner.dart';
import '../../widgets/responsive_columns.dart';
import '../../widgets/responsive_list_view.dart';
import '../../widgets/section_card.dart';
import '../../widgets/term_chips.dart';
import 'copy_button.dart';

/// The analysis at a glance: summary and key points on the main column,
/// symptoms, themes, tests and quick facts on the side.
class SummaryTab extends StatelessWidget {
  const SummaryTab({super.key, required this.report});

  final AnalyzedReport report;

  @override
  Widget build(BuildContext context) {
    final analysis = report.semanticAnalysis;
    final data = report.structuredData;
    final theme = Theme.of(context);

    return ResponsiveListView(
      maxContentWidth: 1200,
      children: [
        const AiDisclaimerBanner(),
        if (analysis.notice case final notice?) _NoticeCard(message: notice),
        ResponsiveColumns(
          primary: [
            SectionCard(
              title: 'Resumo',
              icon: Icons.summarize_outlined,
              trailing: CopyButton(text: analysis.summary),
              child: SelectableText(
                analysis.summary,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
              ),
            ),
            if (analysis.keyPoints.isNotEmpty)
              SectionCard(
                title: 'Pontos-chave',
                icon: Icons.checklist,
                child: _NumberedList(items: analysis.keyPoints),
              ),
          ],
          secondary: [
            SectionCard(
              title: 'Visão rápida',
              icon: Icons.insights_outlined,
              child: _QuickFacts(
                facts: [
                  ('Idade', data.age ?? '—'),
                  ('Sessões', data.sessionCount?.toString() ?? '—'),
                  ('Testes', '${data.tests.length}'),
                  ('Datas', '${data.dates.length}'),
                ],
              ),
            ),
            SectionCard(
              title: 'Sintomas e queixas',
              icon: Icons.monitor_heart_outlined,
              child: TermChips(
                terms: analysis.symptoms,
                emptyMessage: 'Nenhum sintoma identificado.',
              ),
            ),
            SectionCard(
              title: 'Temas relevantes',
              icon: Icons.topic_outlined,
              child: TermChips(
                terms: analysis.themes,
                emptyMessage: 'Nenhum tema identificado.',
              ),
            ),
            if (data.tests.isNotEmpty)
              SectionCard(
                title: 'Testes aplicados',
                icon: Icons.assignment_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final test in data.tests)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(test.name),
                        subtitle: Text(
                          [
                            ?test.score,
                            ?test.classification,
                          ].join(' · ').ifEmpty(test.fullName),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
        Text(
          'Analisado em ${formatDateTime(report.createdAt)} · '
          '${report.wordCount} palavras · '
          'processamento: ${formatDuration(report.processingTime)}',
          style: theme.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}

class _NumberedList extends StatelessWidget {
  const _NumberedList({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        for (final (index, item) in items.indexed)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: colors.primaryContainer,
                foregroundColor: colors.onPrimaryContainer,
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: SelectableText(item),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _QuickFacts extends StatelessWidget {
  const _QuickFacts({required this.facts});

  final List<(String, String)> facts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final (label, value) in facts)
              Container(
                width: itemWidth,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(value, style: theme.textTheme.titleLarge),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: colors.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: colors.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
