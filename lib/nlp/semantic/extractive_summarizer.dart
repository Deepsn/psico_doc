import 'dart:math';

import '../common/portuguese_stopwords.dart';
import '../common/text_patterns.dart';

/// Classical extractive summarization with TF-IDF, the same family of
/// techniques used by Salvador et al. (2024).
///
/// Each sentence is treated as a "document": words frequent in the report
/// but concentrated in few sentences get higher weights. The best-scored
/// sentences are returned in their original order.
class ExtractiveSummarizer {
  const ExtractiveSummarizer({
    this.maxSentences = 4,
    this.minWordsPerSentence = 6,
  });

  final int maxSentences;
  final int minWordsPerSentence;

  /// Sentences with conclusions or hypotheses matter most in a report.
  static final _conclusiveCue = anyTermPattern(
    splitTerms(
      'conclu*, suger*, indic*, recomend*, hipótese*, diagnóstic*, '
      'compatível, compatíveis, evidenci*',
    ),
  );
  static const _conclusiveBonus = 1.5;

  List<String> summarize(List<String> sentences) {
    final candidates = sentences
        .where((sentence) => sentence.split(' ').length >= minWordsPerSentence)
        .toList();
    if (candidates.length <= 2) return candidates;

    final wordsPerSentence = candidates.map(_contentWords).toList();
    final weights = _tfIdfWeights(wordsPerSentence);
    final scores = [
      for (var i = 0; i < candidates.length; i++)
        _score(candidates[i], wordsPerSentence[i], weights),
    ];

    final summaryLength = (candidates.length * 0.3).round();
    final ranking = List.generate(candidates.length, (i) => i)
      ..sort((a, b) => scores[b].compareTo(scores[a]));
    final bestIndexes =
        ranking.take(summaryLength.clamp(2, maxSentences)).toList()..sort();

    return [for (final i in bestIndexes) candidates[i]];
  }

  List<String> _contentWords(String sentence) => tokenize(sentence)
      .where((word) => word.length > 2 && !portugueseStopwords.contains(word))
      .toList();

  /// weight(word) = term frequency in the report × inverse sentence frequency.
  Map<String, double> _tfIdfWeights(List<List<String>> wordsPerSentence) {
    final termFrequency = <String, int>{};
    final sentenceFrequency = <String, int>{};

    for (final words in wordsPerSentence) {
      for (final word in words) {
        termFrequency[word] = (termFrequency[word] ?? 0) + 1;
      }
      for (final word in words.toSet()) {
        sentenceFrequency[word] = (sentenceFrequency[word] ?? 0) + 1;
      }
    }

    final sentenceCount = wordsPerSentence.length;
    return {
      for (final MapEntry(key: word, value: tf) in termFrequency.entries)
        word: tf * (log(sentenceCount / sentenceFrequency[word]!) + 1),
    };
  }

  /// Average word weight, so long sentences are not automatically favored.
  double _score(
    String sentence,
    List<String> words,
    Map<String, double> weights,
  ) {
    if (words.isEmpty) return 0;
    final total = words.fold(0.0, (sum, word) => sum + weights[word]!);
    final bonus = _conclusiveCue.hasMatch(sentence) ? _conclusiveBonus : 1.0;
    return total / words.length * bonus;
  }
}
