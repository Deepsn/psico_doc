import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:psico_doc/models/analyzed_report.dart';
import 'package:psico_doc/models/patient_filter.dart';
import 'package:psico_doc/models/report_share.dart';
import 'package:psico_doc/nlp/analysis_pipeline.dart';

import 'fixtures/sample_reports.dart';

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

  test('round-trips the normalized patient and scopes by it', () async {
    final sample = sampleReports.first;
    final report = await AnalysisPipeline().run(
      title: sample.title,
      rawText: sample.text,
      patient: '  Paciente   012 ',
    );
    final withoutPatient = await AnalysisPipeline().run(
      title: sample.title,
      rawText: sample.text,
      patient: '   ',
    );

    final restored = AnalyzedReport.fromJson(
      jsonDecode(jsonEncode(report.toJson())) as Map<String, dynamic>,
    );

    expect(restored.patient, 'Paciente 012');
    expect(withoutPatient.patient, isNull);
    expect(
      const PatientFilter.single('Paciente 012').matches(restored),
      isTrue,
    );
    expect(
      const PatientFilter.single('Paciente 012').matches(withoutPatient),
      isFalse,
    );
    expect(
      const PatientFilter.withoutPatient().matches(withoutPatient),
      isTrue,
    );
    expect(const PatientFilter.all().matches(restored), isTrue);
  });

  test('shares only the result, never the report text', () async {
    final sample = sampleReports.first;
    final report = await AnalysisPipeline().run(
      title: sample.title,
      rawText: sample.text,
      patient: 'Paciente 012',
    );

    final content = sharedReportContent(report);
    final encoded = jsonEncode(content);

    expect(content.keys, {
      'title',
      'analyzed_at',
      'summary',
      'key_points',
      'symptoms',
      'themes',
    });
    expect(content['summary'], report.semanticAnalysis.summary);
    expect(encoded, isNot(contains('Paciente 012')));
    expect(encoded, isNot(contains(report.anonymizedText)));
    expect(encoded, isNot(contains('Mariana')));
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
