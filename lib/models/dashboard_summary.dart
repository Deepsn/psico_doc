import 'analyzed_report.dart';

class DashboardSummary {
  const DashboardSummary({
    required this.reportCount,
    required this.recentReportCount,
    required this.sessionCount,
    required this.testCount,
    required this.topSymptoms,
    required this.topThemes,
  });

  factory DashboardSummary.fromReports(
    List<AnalyzedReport> reports, {
    DateTime? now,
  }) {
    final recentSince = (now ?? DateTime.now()).subtract(recentPeriod);
    return DashboardSummary(
      reportCount: reports.length,
      recentReportCount: reports
          .where((report) => report.createdAt.isAfter(recentSince))
          .length,
      sessionCount: reports.fold(
        0,
        (sum, report) => sum + (report.structuredData.sessionCount ?? 0),
      ),
      testCount: reports.fold(
        0,
        (sum, report) => sum + report.structuredData.tests.length,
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

  static const recentPeriod = Duration(days: 7);

  final int reportCount;

  final int recentReportCount;

  final int sessionCount;
  final int testCount;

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
