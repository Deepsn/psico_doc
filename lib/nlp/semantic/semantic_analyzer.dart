import '../../models/segmented_document.dart';
import '../../models/semantic_analysis.dart';

/// Stage 4 – produces the summary, key points, symptoms and themes of an
/// anonymized report.
abstract interface class SemanticAnalyzer {
  Future<SemanticAnalysis> analyze(SegmentedDocument document);
}
