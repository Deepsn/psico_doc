import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:psico_sintese/data/sample_reports.dart';
import 'package:psico_sintese/models/analyzed_report.dart';
import 'package:psico_sintese/nlp/analysis_pipeline.dart';

void main() {
  test('round-trips an analyzed report through JSON', () async {
    final sample = sampleReports.first;
    final report = await AnalysisPipeline().run(
      title: sample.title,
      rawText: sample.text,
    );

    final json = jsonDecode(jsonEncode(report.toJson()));
    final restored = AnalyzedReport.fromJson(json as Map<String, dynamic>);

    expect(restored.toJson(), report.toJson());
    expect(restored.createdAt, report.createdAt);
    expect(restored.structuredData.tests, isNotEmpty);
    expect(restored.anonymization.entities, isNotEmpty);
  });

  test('never serializes the original text', () async {
    final sample = sampleReports.first;
    final report = await AnalysisPipeline().run(
      title: sample.title,
      rawText: sample.text,
    );

    final payload = jsonEncode(report.toJson());

    expect(payload, isNot(contains(sample.text)));
  });
}
