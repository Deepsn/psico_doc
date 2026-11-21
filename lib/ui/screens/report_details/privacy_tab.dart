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
          child: const Text(
            'Antes da análise, nomes, documentos, endereços e contatos do '
            'paciente são ocultados e trocados por identificadores genéricos '
            '(por exemplo, [NOME_1]). As informações originais não são '
            'guardadas nem enviadas à IA. Dados de saúde '
            'são considerados dados pessoais sensíveis pela LGPD '
            '(Lei nº 13.709/2018).',
          ),
        ),
        SectionCard(
          title: 'Informações ocultadas',
          icon: Icons.category_outlined,
          child: entitiesByType.isEmpty
              ? const Text('Nenhum dado pessoal do paciente foi encontrado.')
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
          title: 'Antes de compartilhar',
          icon: Icons.warning_amber_rounded,
          child: BulletList(
            items: [
              'A ocultação é automática e pode deixar passar dados escritos '
                  'de forma incomum (abreviações, apelidos, erros de '
                  'digitação).',
              'Nomes de familiares, escolas ou locais citados no relato '
                  'podem não ser reconhecidos.',
              'Releia a aba "Texto anonimizado" antes de compartilhar o '
                  'conteúdo com outros profissionais.',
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
                  label: Text(
                    '${entity.placeholder} · '
                    '${entity.occurrences == 1 ? '1 vez' : '${entity.occurrences} vezes'}',
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
