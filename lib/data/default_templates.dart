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
