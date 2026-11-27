import 'analyzed_report.dart';

enum ShareValidity {
  week('7 dias', Duration(days: 7)),
  month('30 dias', Duration(days: 30)),
  quarter('90 dias', Duration(days: 90));

  const ShareValidity(this.label, this.duration);

  final String label;
  final Duration duration;
}

class ReportShare {
  const ReportShare({
    required this.token,
    required this.reportId,
    required this.title,
    required this.createdAt,
    required this.expiresAt,
  });

  factory ReportShare.fromJson(Map<String, dynamic> json) => ReportShare(
    token: json['token'] as String,
    reportId: json['report_id'] as String,
    title: json['title'] as String? ?? 'Laudo compartilhado',
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    expiresAt: DateTime.parse(json['expires_at'] as String).toLocal(),
  );

  final String token;
  final String reportId;
  final String title;
  final DateTime createdAt;
  final DateTime expiresAt;

  bool isExpired(DateTime now) => !expiresAt.isAfter(now);
}

Map<String, dynamic> sharedReportContent(AnalyzedReport report) {
  final analysis = report.semanticAnalysis;
  return {
    'title': report.title,
    'analyzed_at': report.createdAt.toUtc().toIso8601String(),
    'summary': analysis.summary,
    'key_points': analysis.keyPoints,
    'symptoms': analysis.symptoms,
    'themes': analysis.themes,
  };
}
