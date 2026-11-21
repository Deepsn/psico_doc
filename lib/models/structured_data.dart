import 'segmented_document.dart';

class ExtractedDate {
  const ExtractedDate({
    required this.raw,
    required this.date,
    required this.context,
  });

  final String raw;
  final DateTime date;
  final String context;
}

class PsychTestResult {
  const PsychTestResult({
    required this.name,
    required this.fullName,
    required this.context,
    this.score,
    this.classification,
  });

  final String name;
  final String fullName;

  final String context;

  final String? score;

  final String? classification;
}

class StructuredData {
  const StructuredData({
    required this.sections,
    required this.dates,
    required this.tests,
    this.age,
    this.sessionCount,
  });

  final List<DocumentSection> sections;

  final List<ExtractedDate> dates;
  final List<PsychTestResult> tests;
  final String? age;
  final int? sessionCount;
}
