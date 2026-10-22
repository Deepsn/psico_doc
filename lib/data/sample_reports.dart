/// Fictional reports for demonstrations and tests.
///
/// Every name, document number and contact below is invented.
class SampleReport {
  const SampleReport({required this.title, required this.text});

  final String title;
  final String text;
}

const sampleReports = [
  SampleReport(
    title: 'Avaliação neuropsicológica – adulto',
    text: '''
LAUDO PSICOLÓGICO

1. Identificação
Nome: Mariana Alves Ferreira
Data de nascimento: 14/05/1990
Idade: 34 anos
CPF: 123.456.789-09
Telefone: (11) 98765-4321
E-mail: mariana.ferreira@email.com
Endereço: Rua das Acácias, 120 – CEP 04567-890
Solicitante: Dr. Ricardo Menezes (psiquiatra)
Psicóloga responsável: Ana Paula Lima – CRP 06/123456

2. Descrição da demanda
A paciente foi encaminhada em 05/02/2024 para avaliação neuropsicológica devido a queixas de esquecimento e dificuldade de concentração no trabalho. Mariana relata ansiedade intensa há cerca de um ano, com piora após a demissão do marido. Refere insônia inicial, cansaço durante o dia e irritabilidade. Nega ideação suicida e nega uso de álcool ou outras substâncias.

3. Procedimento
Foram realizadas 6 sessões entre 12/02/2024 e 18/03/2024, incluindo entrevista clínica, anamnese e aplicação de instrumentos padronizados. Foram utilizados o NEUPSILIN, o TEADI, o BAI e o BDI-II.

4. Análise
No NEUPSILIN, a paciente apresentou desempenho médio inferior nas tarefas de memória de trabalho e atenção, com preservação das funções de linguagem e orientação. No TEADI, obteve percentil 25, classificação média inferior. O BAI indicou escore de 28 pontos, compatível com ansiedade de nível moderado. No BDI-II, apresentou escore 12, classificado como mínimo. Durante as sessões, mostrou-se colaborativa, porém apreensiva e com preocupações excessivas em relação ao desempenho profissional.

5. Conclusão
Os resultados indicam prejuízos atencionais leves, compatíveis com interferência de sintomas ansiosos, sem evidência de quadro neurocognitivo primário. Recomenda-se psicoterapia com foco em manejo da ansiedade e higiene do sono, além de reavaliação em seis meses. Sugere-se acompanhamento psiquiátrico conjunto.

São Paulo, 25 de março de 2024.
''',
  ),
  SampleReport(
    title: 'Avaliação psicológica infantil',
    text: '''
RELATÓRIO DE AVALIAÇÃO PSICOLÓGICA

Identificação
Nome: Pedro Henrique Costa
Data de nascimento: 03/09/2015
Idade: 8 anos e 7 meses
Escolaridade: 3º ano do Ensino Fundamental
Responsável: Juliana Costa (mãe)
Telefone: (21) 99876-5432
Prontuário nº 2024/0457

Motivo do encaminhamento
Pedro foi encaminhado pela escola em março de 2024 devido a dificuldades de aprendizagem, desatenção em sala de aula e inquietação motora. A professora relata que ele não conclui as atividades, distrai-se com facilidade e apresenta baixo rendimento escolar em leitura e escrita. A mãe, Juliana, refere que o filho é agitado em casa, tem dificuldade para dormir e apresenta episódios de agressividade quando contrariado.

Procedimentos
Foram realizadas 8 sessões, incluindo entrevista de anamnese com a mãe em 02/04/2024, observação lúdica, contato com a escola e aplicação do WISC-IV, do TDE-II e do HTP.

Resultados
No WISC-IV, Pedro obteve QI total de 92, classificação média, com índice de memória operacional na faixa média inferior. No TDE-II, apresentou desempenho inferior em leitura e escrita. No HTP, observaram-se indicadores de ansiedade e sentimento de inferioridade. Os marcos do desenvolvimento neuropsicomotor foram atingidos dentro do esperado, segundo a mãe.

Conclusão
O conjunto de dados sugere dificuldades atencionais e de aprendizagem, sem rebaixamento intelectual. A hipótese de transtorno do déficit de atenção deve ser investigada por avaliação médica. Recomenda-se acompanhamento psicopedagógico, orientação aos pais e à escola, e encaminhamento para avaliação neuropediátrica.
''',
  ),
  SampleReport(
    title: 'Evolução clínica – psicoterapia',
    text: '''
PRONTUÁRIO – REGISTRO DE EVOLUÇÃO

Paciente: Carlos Eduardo Ramos
Idade: 52 anos
Telefone: (31) 3456-7890
Registro 88213

Sessão de 10/01/2024
Carlos relata tristeza persistente desde o falecimento do pai, ocorrido em novembro de 2023. Apresenta choro frequente ao falar do assunto, desânimo e isolamento social. Refere despertares noturnos e perda de apetite. Nega ideação suicida.

Sessão de 24/01/2024
Paciente refere leve melhora do sono. Relata conflitos com a esposa, que, segundo ele, "não entende o luto". Trabalhamos estratégias de enfrentamento e o resgate de atividades prazerosas.

Sessão de 07/02/2024
Carlos voltou a frequentar a academia e retomou contato com amigos. Ainda apresenta ruminações sobre a doença do pai, com sentimento de culpa. Humor menos rebaixado.

Sessão de 21/02/2024
Relata melhora significativa do humor e do apetite. Retornou ao trabalho em tempo integral. Sem choro durante a sessão.

Observações
Evolução favorável ao longo de 4 sessões. Recomenda-se manter a psicoterapia quinzenal e avaliar a possibilidade de alta em três meses.
''',
  ),
];
