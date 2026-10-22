import '../../models/anonymization.dart';
import '../common/text_patterns.dart';
import 'entity_match.dart';

/// Rule-based Named Entity Recognition (NER) for person names in Portuguese.
///
/// Combines two classic strategies:
///  * **Context triggers** – words that usually come right before a name,
///    such as "Paciente:", "a mãe" or "Dra.".
///  * **Gazetteer** – a list of common Brazilian first names.
///
/// Candidates are then trimmed, so capitalized words that are not names
/// ("Pai: Não informado", "Maria Relata") are left out.
class NameRecognizer {
  NameRecognizer();

  /// Titles that may be followed by a period: "Dra. Ana".
  static final _titleTriggers = 'srta sra sr dra dr profa prof'.split(' ');

  /// Words that may be followed by ":" or ",": "Paciente: Ana", "mãe, Ana".
  static final _wordTriggers = splitTerms('''
    nome completo, nome, paciente, cliente, avaliado, avaliada, avaliando,
    avalianda, criança, adolescente, menor, responsável, mãe, pai, genitora,
    genitor, filho, filha, irmão, irmã, esposo, esposa, marido, companheiro,
    companheira, namorado, namorada, avó, avô, tia, tio, professora, professor,
    psicóloga responsável, psicólogo responsável, psicóloga, psicólogo, médica,
    médico, interessada, interessado, solicitante
  ''');

  static final _commonFirstNames =
      '''
    Maria Ana Francisca Antônia Adriana Juliana Márcia Fernanda Patrícia Aline
    Sandra Camila Amanda Bruna Jéssica Letícia Júlia Luciana Vanessa Mariana
    Gabriela Rafaela Beatriz Larissa Carla Daniela Isabela Sofia Laura Alice
    Helena Valentina Manuela Lívia Heloísa Lorena Cecília Eduarda Natália
    Débora Renata Tatiana Simone Cristina Raquel Priscila Tânia Paula Joana
    Lúcia Sônia Regina Cláudia Rita Teresa Fabiana Carolina Bianca Yasmin
    Elisa Marta José João Antônio Francisco Carlos Paulo Pedro Lucas Luiz
    Luís Marcos Gabriel Rafael Daniel Marcelo Bruno Eduardo Felipe Raimundo
    Rodrigo Manoel Mateus André Fernando Fábio Leonardo Gustavo Guilherme
    Leandro Tiago Thiago Ricardo Diego Vinícius Henrique Miguel Arthur Heitor
    Bernardo Davi Samuel Enzo Nicolas Murilo Caio Igor Otávio Sérgio Roberto
    Jorge Alexandre Márcio Renato Júlio Mário Sebastião Benedito Joaquim
  '''
          .trim()
          .split(RegExp(r'\s+'));

  /// Capitalized words that often follow a trigger but are not names.
  static final _notNames =
      '''
    não sim nenhum nenhuma ausente desconhecido desconhecida informado
    informada consta ela ele elas eles relata relatou refere referiu apresenta
    apresentou nega negou informa informou segundo conforme durante após
    atualmente escola colégio estadual municipal particular centro clínica
    hospital unidade ubs caps ensino fundamental médio superior idade sexo
    feminino masculino data escolaridade profissão estado civil solteiro
    solteira casado casada divorciado divorciada viúvo viúva natural endereço
    telefone cpf rg crp avaliação laudo dr dra sr sra srta prof profa
  '''
          .trim()
          .split(RegExp(r'\s+'))
          .toSet();

  static final _particles = {'da', 'de', 'do', 'das', 'dos'};

  static final _triggerPattern = RegExp(
    '$wordStart(?:'
    '(?:${_titleTriggers.map(_anyCase).join('|')})\\.?'
    '|(?:${_wordTriggers.map(_anyCase).join('|')})[ \\t]*[:,]?'
    ')[ \\t]+(?<value>$properNounSequence)',
    unicode: true,
  );

  /// The look-behind skips places named after saints: "São Paulo".
  static final _gazetteerPattern = RegExp(
    '$wordStart(?<!(?:São|Santo|Santa)[ \\t])'
    '(?=(?:${_commonFirstNames.join('|')})$wordEnd)'
    '$properNounSequence',
    unicode: true,
  );

  List<EntityMatch> findNames(String text) {
    final candidates = [
      for (final match in _triggerPattern.allMatches(text))
        (start: match.end - match.namedGroup('value')!.length, end: match.end),
      for (final match in _gazetteerPattern.allMatches(text))
        (start: match.start, end: match.end),
    ];

    return candidates
        .map((span) => _trimToName(text, span.start, span.end))
        .nonNulls
        .toList();
  }

  /// Keeps the leading words of the candidate up to the first word that is
  /// not a name, dropping dangling particles ("Maria da").
  EntityMatch? _trimToName(String text, int start, int end) {
    final words = RegExp(r'\S+').allMatches(text.substring(start, end));
    var nameEnd = start;

    for (final word in words) {
      final lowerCaseWord = word[0]!.toLowerCase();
      if (_notNames.contains(lowerCaseWord)) break;
      if (!_particles.contains(lowerCaseWord)) nameEnd = start + word.end;
    }

    if (nameEnd == start) return null;
    return EntityMatch(
      start: start,
      end: nameEnd,
      type: SensitiveDataType.personName,
    );
  }

  /// "mãe" → "(?:[Mm]ãe|MÃE)", matching "mãe", "Mãe" and "MÃE".
  static String _anyCase(String word) {
    final first = word[0];
    final rest = word.substring(1);
    return '(?:[${first.toUpperCase()}$first]$rest|${word.toUpperCase()})';
  }
}
