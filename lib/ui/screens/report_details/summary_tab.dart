import 'package:flutter/material.dart';

import '../../../models/analyzed_report.dart';
import '../../formatters.dart';
import '../../widgets/ai_disclaimer_banner.dart';
import '../../widgets/bullet_list.dart';
import '../../widgets/engine_badge.dart';
import '../../widgets/responsive_list_view.dart';
import '../../widgets/section_card.dart';
import '../../widgets/term_chips.dart';
import 'copy_button.dart';

class SummaryTab extends StatelessWidget {
  const SummaryTab({super.key, required this.report});

  final AnalyzedReport report;

  @override
  Widget build(BuildContext context) {
    final analysis = report.semanticAnalysis;
    final theme = Theme.of(context);

    return ResponsiveListView(
      children: [
        const AiDisclaimerBanner(),
        if (analysis.notice case final notice?) _NoticeCard(message: notice),
        SectionCard(
          title: 'Resumo',
          icon: Icons.summarize_outlined,
          trailing: CopyButton(text: analysis.summary),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EngineBadge(analysis: analysis),
              const SizedBox(height: 12),
              SelectableText(
                analysis.summary,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
            ],
          ),
        ),
        if (analysis.keyPoints.isNotEmpty)
          SectionCard(
            title: 'Pontos-chave',
            icon: Icons.checklist,
            child: BulletList(items: analysis.keyPoints),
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
