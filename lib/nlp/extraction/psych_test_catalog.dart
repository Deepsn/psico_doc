/// A psychological test (instrument) the extractor can recognize.
class PsychTestInfo {
  const PsychTestInfo({
    required this.name,
    required this.fullName,
    required this.aliases,
  });

  final String name;
  final String fullName;

  /// Spellings found in reports. Longer aliases must come first so that
  /// "WISC-IV" is preferred over "WISC".
  final List<String> aliases;
}

/// Instruments frequently cited in Brazilian psychological reports.
/// Extend this list to recognize new tests.
const psychTestCatalog = [
  PsychTestInfo(
    name: 'NEUPSILIN',
    fullName: 'Instrumento de Avaliação Neuropsicológica Breve',
    aliases: ['NEUPSILIN-Inf', 'NEUPSILIN', 'Neupsilin'],
  ),
  PsychTestInfo(
    name: 'TEADI',
    fullName: 'Teste de Atenção Dividida',
    aliases: ['TEADI-2', 'TEADI'],
  ),
  PsychTestInfo(
    name: 'TEACO-FF',
    fullName: 'Teste de Atenção Concentrada',
    aliases: ['TEACO-FF', 'TEACO'],
  ),
  PsychTestInfo(
    name: 'TEALT',
    fullName: 'Teste de Atenção Alternada',
    aliases: ['TEALT-2', 'TEALT'],
  ),
  PsychTestInfo(
    name: 'BPA-2',
    fullName: 'Bateria Psicológica para Avaliação da Atenção',
    aliases: ['BPA-2', 'BPA'],
  ),
  PsychTestInfo(
    name: 'WISC-IV',
    fullName: 'Escala Wechsler de Inteligência para Crianças',
    aliases: ['WISC-IV', 'WISC IV', 'WISC'],
  ),
  PsychTestInfo(
    name: 'WAIS-III',
    fullName: 'Escala Wechsler de Inteligência para Adultos',
    aliases: ['WAIS-III', 'WAIS III', 'WAIS'],
  ),
  PsychTestInfo(
    name: 'BDI-II',
    fullName: 'Inventário de Depressão de Beck',
    aliases: ['BDI-II', 'BDI'],
  ),
  PsychTestInfo(
    name: 'BAI',
    fullName: 'Inventário de Ansiedade de Beck',
    aliases: ['BAI'],
  ),
  PsychTestInfo(
    name: 'HTP',
    fullName: 'Casa-Árvore-Pessoa',
    aliases: ['H-T-P', 'HTP'],
  ),
  PsychTestInfo(
    name: 'Palográfico',
    fullName: 'Teste Palográfico',
    aliases: ['Palográfico', 'PALOGRÁFICO'],
  ),
  PsychTestInfo(
    name: 'SRS-2',
    fullName: 'Escala de Responsividade Social',
    aliases: ['SRS-2'],
  ),
  PsychTestInfo(
    name: 'Bender',
    fullName: 'Teste Gestáltico Visomotor de Bender',
    aliases: ['Bender'],
  ),
  PsychTestInfo(
    name: 'Figuras de Rey',
    fullName: 'Figuras Complexas de Rey',
    aliases: ['Figuras Complexas de Rey', 'Figura Complexa de Rey'],
  ),
  PsychTestInfo(
    name: 'RAVLT',
    fullName: 'Teste de Aprendizagem Auditivo-Verbal de Rey',
    aliases: ['RAVLT'],
  ),
  PsychTestInfo(
    name: 'TDE-II',
    fullName: 'Teste de Desempenho Escolar',
    aliases: ['TDE-II', 'TDE'],
  ),
  PsychTestInfo(
    name: 'Raven',
    fullName: 'Matrizes Progressivas de Raven',
    aliases: ['Raven'],
  ),
  PsychTestInfo(
    name: 'Rorschach',
    fullName: 'Método de Rorschach',
    aliases: ['Rorschach'],
  ),
];
