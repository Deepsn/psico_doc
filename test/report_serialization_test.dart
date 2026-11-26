import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:psico_doc/data/sample_reports.dart';
import 'package:psico_doc/models/analyzed_report.dart';
import 'package:psico_doc/models/client_filter.dart';
import 'package:psico_doc/nlp/analysis_pipeline.dart';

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

  test('round-trips the normalized client and scopes by it', () async {
    final sample = sampleReports.first;
    final report = await AnalysisPipeline().run(
      title: sample.title,
      rawText: sample.text,
      client: '  Cliente   012 ',
    );
    final withoutClient = await AnalysisPipeline().run(
      title: sample.title,
      rawText: sample.text,
      client: '   ',
    );

    final restored = AnalyzedReport.fromJson(
      jsonDecode(jsonEncode(report.toJson())) as Map<String, dynamic>,
    );

    expect(restored.client, 'Cliente 012');
    expect(withoutClient.client, isNull);
    expect(const ClientFilter.single('Cliente 012').matches(restored), isTrue);
    expect(
      const ClientFilter.single('Cliente 012').matches(withoutClient),
      isFalse,
    );
    expect(const ClientFilter.withoutClient().matches(withoutClient), isTrue);
    expect(const ClientFilter.all().matches(restored), isTrue);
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
