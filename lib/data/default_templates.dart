import '../models/report_template.dart';

/// Templates available before the psychologist creates their own.
///
/// Headings match the ones the analyzer recognizes (see DocumentSegmenter),
/// so a filled-in template is split into sections automatically.
const defaultTemplates = [
  ReportTemplate(
    id: 'default-laudo-cfp',
    name: 'Laudo psicológico',
    description: 'Estrutura da Resolução CFP nº 06/2019',
    fields: [
      ReportTemplateField(
        id: 'patient-name',
        label: 'Nome',
        type: ReportFieldType.text,
      ),
      ReportTemplateField(
        id: 'birth-date',
        label: 'Data de nascimento',
        type: ReportFieldType.date,
      ),
      ReportTemplateField(
        id: 'purpose',
        label: 'Finalidade',
        type: ReportFieldType.multiline,
      ),
      ReportTemplateField(
        id: 'requester',
        label: 'Solicitante',
        type: ReportFieldType.dropdown,
        options: [
          'Escola',
          'Família',
          'Profissional de saúde',
          'Demanda espontânea',
        ],
      ),
      ReportTemplateField(
        id: 'sessions',
        label: 'Número de sessões',
        type: ReportFieldType.singleChoice,
        options: ['1 a 3', '4 a 8', '9 ou mais'],
      ),
      ReportTemplateField(
        id: 'instruments',
        label: 'Instrumentos utilizados',
        type: ReportFieldType.multiChoice,
        options: ['Entrevista', 'Observação', 'Testes psicológicos', 'Escalas'],
      ),
      ReportTemplateField(
        id: 'analysis',
        label: 'Análise',
        type: ReportFieldType.multiline,
      ),
      ReportTemplateField(
        id: 'conclusion',
        label: 'Conclusão',
        type: ReportFieldType.multiline,
      ),
    ],
    content: '''
LAUDO PSICOLÓGICO

1. Identificação
Nome:
Data de nascimento:
Idade:
Solicitante:
Finalidade:
Psicóloga(o) responsável:
CRP:

2. Descrição da demanda


3. Procedimento
Instrumentos utilizados:
Número de sessões:


4. Análise


5. Conclusão


6. Referências


Local, {data}.
''',
  ),
  ReportTemplate(
    id: 'default-neuropsicologica',
    name: 'Avaliação neuropsicológica',
    description: 'Anamnese, instrumentos, resultados e encaminhamentos',
    fields: [
      ReportTemplateField(
        id: 'patient-name',
        label: 'Nome',
        type: ReportFieldType.text,
      ),
      ReportTemplateField(
        id: 'assessment-date',
        label: 'Data da avaliação',
        type: ReportFieldType.date,
      ),
      ReportTemplateField(
        id: 'history',
        label: 'Anamnese',
        type: ReportFieldType.multiline,
      ),
      ReportTemplateField(
        id: 'instruments',
        label: 'Instrumentos utilizados',
        type: ReportFieldType.multiChoice,
        options: ['NEUPSILIN', 'TEADI', 'WAIS', 'Entrevista clínica'],
      ),
      ReportTemplateField(
        id: 'results',
        label: 'Resultados',
        type: ReportFieldType.multiline,
      ),
      ReportTemplateField(
        id: 'conclusion',
        label: 'Conclusão',
        type: ReportFieldType.multiline,
      ),
    ],
    content: '''
AVALIAÇÃO NEUROPSICOLÓGICA

Identificação
Nome:
Data de nascimento:
Idade:
Escolaridade:
Responsável:

Motivo do encaminhamento


Anamnese


Instrumentos utilizados
NEUPSILIN:
TEADI:


Resultados


Hipótese diagnóstica


Conclusão


Encaminhamentos


Data da avaliação: {data}
''',
  ),
  ReportTemplate(
    id: 'default-evolucao',
    name: 'Evolução de sessão',
    description: 'Registro de prontuário para cada atendimento',
    fields: [
      ReportTemplateField(
        id: 'patient-name',
        label: 'Paciente',
        type: ReportFieldType.text,
      ),
      ReportTemplateField(
        id: 'session-date',
        label: 'Data da sessão',
        type: ReportFieldType.date,
      ),
      ReportTemplateField(
        id: 'complaint',
        label: 'Queixa trazida',
        type: ReportFieldType.multiline,
      ),
      ReportTemplateField(
        id: 'interventions',
        label: 'Intervenções realizadas',
        type: ReportFieldType.multiline,
      ),
      ReportTemplateField(
        id: 'observations',
        label: 'Observações clínicas',
        type: ReportFieldType.multiline,
      ),
      ReportTemplateField(
        id: 'referrals',
        label: 'Encaminhamentos',
        type: ReportFieldType.multiline,
      ),
    ],
    content: '''
PRONTUÁRIO – REGISTRO DE EVOLUÇÃO

Paciente:
Registro:

Sessão de {data}
Queixa trazida:
Intervenções realizadas:
Observações clínicas:
Encaminhamentos:
''',
  ),
];
