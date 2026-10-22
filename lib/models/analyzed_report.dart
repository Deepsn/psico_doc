import 'anonymization.dart';
import 'semantic_analysis.dart';
import 'structured_data.dart';

/// The output of the analysis pipeline for one report.
///
/// Only anonymized content is kept: the original text is discarded as soon
/// as the anonymization stage finishes.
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

  /// Average silent reading speed used for the reading-time estimates.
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

  /// Estimated time saved by reading the summary instead of the full report.
  Duration get estimatedReadingTimeSaved {
    final summaryWords = semanticAnalysis.summary.split(RegExp(r'\s+')).length;
    final savedWords = (wordCount - summaryWords).clamp(0, wordCount);
    return Duration(seconds: (savedWords * 60 / _wordsPerMinute).round());
  }
}
