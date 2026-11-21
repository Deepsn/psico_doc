import '../../models/segmented_document.dart';
import '../../models/semantic_analysis.dart';

abstract interface class SemanticAnalyzer {
  Future<SemanticAnalysis> analyze(SegmentedDocument document);
}
