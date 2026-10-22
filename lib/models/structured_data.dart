import 'segmented_document.dart';

/// A date found in the report, with the sentence it appeared in.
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

/// A psychological test mentioned in the report (e.g. NEUPSILIN, TEADI).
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

  /// Sentence where the test was mentioned.
  final String context;

  /// E.g. "Percentil 25" or "Escore 32", when found next to the test name.
  final String? score;

  /// E.g. "Média inferior", when found next to the test name.
  final String? classification;
}

/// Information extracted with rule-based techniques (regular expressions).
class StructuredData {
  const StructuredData({
    required this.sections,
    required this.dates,
    required this.tests,
    this.age,
    this.sessionCount,
  });

  final List<DocumentSection> sections;

  /// Sorted chronologically, to work as a timeline of the case.
  final List<ExtractedDate> dates;
  final List<PsychTestResult> tests;
  final String? age;
  final int? sessionCount;
}
