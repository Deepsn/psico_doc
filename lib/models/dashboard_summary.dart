import 'analyzed_report.dart';

/// Aggregated indicators shown on the dashboard.
class DashboardSummary {
  const DashboardSummary({
    required this.reportCount,
    required this.anonymizedItemCount,
    required this.testCount,
    required this.readingTimeSaved,
    required this.topSymptoms,
    required this.topThemes,
  });

  factory DashboardSummary.fromReports(List<AnalyzedReport> reports) {
    return DashboardSummary(
      reportCount: reports.length,
      anonymizedItemCount: reports.fold(
        0,
        (sum, report) => sum + report.anonymization.totalOccurrences,
      ),
      testCount: reports.fold(
        0,
        (sum, report) => sum + report.structuredData.tests.length,
      ),
      readingTimeSaved: reports.fold(
        Duration.zero,
        (sum, report) => sum + report.estimatedReadingTimeSaved,
      ),
      topSymptoms: _countReportsPerTerm(
        reports.map((report) => report.semanticAnalysis.symptoms),
      ),
      topThemes: _countReportsPerTerm(
        reports.map((report) => report.semanticAnalysis.themes),
      ),
    );
  }

  static const _maxRankedTerms = 6;

  final int reportCount;
  final int anonymizedItemCount;
  final int testCount;
  final Duration readingTimeSaved;

  /// Term → number of reports that mention it, most frequent first.
  final List<MapEntry<String, int>> topSymptoms;
  final List<MapEntry<String, int>> topThemes;

  static List<MapEntry<String, int>> _countReportsPerTerm(
    Iterable<List<String>> termsPerReport,
  ) {
    final counts = <String, int>{};
    for (final terms in termsPerReport) {
      for (final term in terms.toSet()) {
        counts[term] = (counts[term] ?? 0) + 1;
      }
    }
    final ranked = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return ranked.take(_maxRankedTerms).toList();
  }
}
