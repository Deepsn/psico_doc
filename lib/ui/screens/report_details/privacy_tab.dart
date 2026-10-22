import 'package:flutter/material.dart';

import '../../../models/analyzed_report.dart';
import '../../../models/anonymization.dart';
import '../../widgets/bullet_list.dart';
import '../../widgets/responsive_list_view.dart';
import '../../widgets/section_card.dart';

class PrivacyTab extends StatelessWidget {
  const PrivacyTab({super.key, required this.report});

  final AnalyzedReport report;

  @override
  Widget build(BuildContext context) {
    final anonymization = report.anonymization;
    final entitiesByType = <SensitiveDataType, List<AnonymizedEntity>>{};
    for (final entity in anonymization.entities) {
      entitiesByType.putIfAbsent(entity.type, () => []).add(entity);
    }

    return ResponsiveListView(
      children: [
        SectionCard(
          title: 'Proteção de dados',
          icon: Icons.shield_outlined,
          child: Text(
            '${anonymization.totalOccurrences} ocorrências de dados pessoais '
            'foram substituídas por marcadores antes da análise. Os valores '
            'originais não são armazenados nem enviados ao modelo de '
            'linguagem. Dados de saúde são dados pessoais sensíveis segundo '
            'a LGPD (Lei nº 13.709/2018).',
          ),
        ),
        SectionCard(
          title: 'Dados anonimizados por tipo',
          icon: Icons.category_outlined,
          child: entitiesByType.isEmpty
              ? const Text('Nenhum dado pessoal foi identificado.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final MapEntry(key: type, value: entities)
                        in entitiesByType.entries)
                      _EntityTypeRow(type: type, entities: entities),
                  ],
                ),
        ),
        const SectionCard(
          title: 'Limitações',
          icon: Icons.warning_amber_rounded,
          child: BulletList(
            items: [
              'Expressões regulares dependem de padrões conhecidos e podem '
                  'não reconhecer formatos inesperados.',
              'O reconhecimento de nomes (NER) baseado em regras pode falhar '
                  'em textos informais ou ambíguos.',
              'Revise o texto anonimizado antes de compartilhá-lo.',
            ],
          ),
        ),
      ],
    );
  }
}

class _EntityTypeRow extends StatelessWidget {
  const _EntityTypeRow({required this.type, required this.entities});

  final SensitiveDataType type;
  final List<AnonymizedEntity> entities;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(type.label, style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entity in entities)
                Chip(
                  label: Text('${entity.placeholder} × ${entity.occurrences}'),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
