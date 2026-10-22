import '../common/text_patterns.dart';

/// Symptom → comma-separated terms that indicate it.
/// Terms ending in `*` are stems ("ansios*" matches "ansiosa").
const symptomTerms = {
  'Ansiedade': 'ansiedade, ansios*, nervosismo, apreensão, apreensiv*',
  'Humor deprimido':
      'tristeza, triste, deprimid*, depressiv*, depressão, humor rebaixado, '
      'anedonia, desesperança',
  'Alterações do sono':
      'insônia, dificuldade para dormir, dificuldades para dormir, '
      'sono agitado, pesadelo*, sonolência, despertares noturnos',
  'Irritabilidade': 'irritabilidade, irritad*, irritável',
  'Desatenção':
      'desatenç*, desatent*, distraí*, distração, dispers*, '
      'dificuldade de atenção, dificuldades de atenção, '
      'dificuldade de concentração, dificuldades de concentração',
  'Hiperatividade/impulsividade':
      'hiperativ*, impulsiv*, inquietação, inquiet*, agitação psicomotora',
  'Isolamento social': 'isolamento, isola-se, isolad*, retraimento, retraíd*',
  'Ideação suicida':
      'ideação suicida, pensamentos de morte, suicíd*, autolesão, '
      'automutilação',
  'Alterações de apetite':
      'perda de apetite, falta de apetite, compulsão alimentar, '
      'perda de peso, ganho de peso',
  'Fadiga/desânimo': 'fadiga, cansaço, desânimo, desanimad*, falta de energia',
  'Crises de pânico': 'pânico, crise de ansiedade, crises de ansiedade',
  'Queixas de memória':
      'esquec*, dificuldade de memória, '
      'dificuldades de memória, prejuízo de memória',
  'Baixa autoestima':
      'baixa autoestima, autoestima rebaixada, sentimento de inferioridade, '
      'menos-valia',
  'Agressividade': 'agressiv*, heteroagressiv*',
  'Choro frequente': 'choro, chorosa, choroso, chora com frequência',
  'Preocupação excessiva':
      'preocupação excessiva, preocupações excessivas, ruminação, '
      'ruminações, pensamentos intrusivos',
  'Dificuldades de aprendizagem':
      'dificuldade de aprendizagem, dificuldades de aprendizagem, '
      'dificuldades escolares, baixo rendimento escolar, dislexia, '
      'discalculia, dificuldade na leitura, dificuldades na leitura',
};

/// Recurring theme → comma-separated terms that indicate it.
const themeTerms = {
  'Família':
      'família, familiar*, mãe, pai, pais, genitor*, filho*, filha*, irmão, '
      'irmã, cônjuge, marido, esposa, esposo',
  'Escola e aprendizagem':
      'escola*, professor*, aprendizag*, alfabetiza*, rendimento escolar, '
      'sala de aula',
  'Trabalho':
      'trabalha, trabalhar, no trabalho, ambiente de trabalho, emprego*, '
      'desemprego, demissão, demitid*, carreira, chefe, colegas de trabalho',
  'Relacionamentos':
      'relacionamento*, namor*, casamento, separação, divórcio, amizade*, '
      'amigos, amigas, conflitos conjugais',
  'Luto e perdas': 'luto, falec*, óbito, morte d*',
  'Saúde física':
      'doença*, dores, dor crônica, cefaleia, medicação, medicamento*, '
      'internação, cirurgia, neurolog*, psiquiatr*',
  'Uso de substâncias':
      'álcool, alcool*, etilis*, drogas, maconha, cocaína, tabagis*',
  'Violência': 'violência, abuso*, bullying, maus-tratos, negligência',
  'Desenvolvimento infantil':
      'marcos do desenvolvimento, desenvolvimento neuropsicomotor, '
      'atraso na fala, atraso de fala, gestação, parto',
};

/// Detects symptoms and themes with keyword lexicons, ignoring negated
/// mentions such as "nega ideação suicida".
class ClinicalLexicon {
  ClinicalLexicon({
    Map<String, String> symptoms = symptomTerms,
    Map<String, String> themes = themeTerms,
  }) : _symptomPatterns = _compile(symptoms),
       _themePatterns = _compile(themes);

  final Map<String, RegExp> _symptomPatterns;
  final Map<String, RegExp> _themePatterns;

  static final _negationCue = anyTermPattern(
    splitTerms('''
      nega, negou, negam, sem, ausência de, ausente, nenhum, nenhuma,
      não apresenta, não apresentou, não relata, não relatou, não refere,
      não referiu, não há, descart*, não foram observad*, não foi observad*
    '''),
  );

  /// Negation only reaches until the previous punctuation or contrast word.
  static final _clauseBoundary = RegExp(
    r'[,;:.]|\s(?:mas|porém|entretanto|contudo|todavia)\s',
  );

  /// Symptoms mentioned (and not negated), most frequent first.
  List<String> findSymptoms(List<String> sentences) =>
      _findTerms(_symptomPatterns, sentences);

  /// Themes mentioned (and not negated), most frequent first.
  List<String> findThemes(List<String> sentences) =>
      _findTerms(_themePatterns, sentences);

  /// Maps free text written by a language model ("ansiedade generalizada")
  /// to the lexicon name ("Ansiedade") so reports can be compared.
  String normalizeSymptom(String text) => _normalize(_symptomPatterns, text);

  String normalizeTheme(String text) => _normalize(_themePatterns, text);

  static Map<String, RegExp> _compile(Map<String, String> lexicon) => {
    for (final MapEntry(key: name, value: terms) in lexicon.entries)
      name: anyTermPattern(splitTerms(terms)),
  };

  List<String> _findTerms(
    Map<String, RegExp> patterns,
    List<String> sentences,
  ) {
    final counts = <String, int>{};
    for (final MapEntry(key: name, value: pattern) in patterns.entries) {
      for (final sentence in sentences) {
        final mentions = pattern
            .allMatches(sentence)
            .where((match) => !_isNegated(sentence, match.start));
        if (mentions.isNotEmpty) {
          counts[name] = (counts[name] ?? 0) + mentions.length;
        }
      }
    }
    final ranked = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final entry in ranked) entry.key];
  }

  bool _isNegated(String sentence, int mentionStart) {
    final clause = sentence
        .substring(0, mentionStart)
        .split(_clauseBoundary)
        .last;
    return _negationCue.hasMatch(clause);
  }

  String _normalize(Map<String, RegExp> patterns, String text) {
    for (final MapEntry(key: name, value: pattern) in patterns.entries) {
      if (pattern.hasMatch(text)) return name;
    }
    return capitalize(text.trim());
  }
}
