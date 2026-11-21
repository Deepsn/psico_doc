import 'anonymization.dart';
import 'semantic_analysis.dart';
import 'structured_data.dart';

class AnalyzedReport {
  const AnalyzedReport({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.anonymization,
    required this.structuredData,
    required this.semanticAnalysis,
    required this.wordCount,
    required this.processingTime,
  });

  static const _wordsPerMinute = 200;

  final String id;
  final String title;
  final DateTime createdAt;
  final AnonymizationResult anonymization;
  final StructuredData structuredData;
  final SemanticAnalysis semanticAnalysis;
  final int wordCount;
  final Duration processingTime;

  String get anonymizedText => anonymization.text;

  Duration get estimatedReadingTimeSaved {
    final summaryWords = semanticAnalysis.summary.split(RegExp(r'\s+')).length;
    final savedWords = (wordCount - summaryWords).clamp(0, wordCount);
    return Duration(seconds: (savedWords * 60 / _wordsPerMinute).round());
  }
}
