import 'segmented_document.dart';

class ExtractedDate {
  const ExtractedDate({
    required this.raw,
    required this.date,
    required this.context,
  });

  factory ExtractedDate.fromJson(Map<String, dynamic> json) {
    return ExtractedDate(
      raw: json['raw'] as String,
      date: DateTime.parse(json['date'] as String),
      context: json['context'] as String,
    );
  }

  final String raw;
  final DateTime date;
  final String context;

  Map<String, dynamic> toJson() => {
    'raw': raw,
    'date': date.toIso8601String(),
    'context': context,
  };
}

class PsychTestResult {
  const PsychTestResult({
    required this.name,
    required this.fullName,
    required this.context,
    this.score,
    this.classification,
  });

  factory PsychTestResult.fromJson(Map<String, dynamic> json) {
    return PsychTestResult(
      name: json['name'] as String,
      fullName: json['full_name'] as String,
      context: json['context'] as String,
      score: json['score'] as String?,
      classification: json['classification'] as String?,
    );
  }

  final String name;
  final String fullName;

  final String context;

  final String? score;

  final String? classification;

  Map<String, dynamic> toJson() => {
    'name': name,
    'full_name': fullName,
    'context': context,
    'score': score,
    'classification': classification,
  };
}

class StructuredData {
  const StructuredData({
    required this.sections,
    required this.dates,
    required this.tests,
    this.age,
    this.sessionCount,
  });

  factory StructuredData.fromJson(Map<String, dynamic> json) {
    return StructuredData(
      sections: [
        for (final item in json['sections'] as List)
          DocumentSection.fromJson(item as Map<String, dynamic>),
      ],
      dates: [
        for (final item in json['dates'] as List)
          ExtractedDate.fromJson(item as Map<String, dynamic>),
      ],
      tests: [
        for (final item in json['tests'] as List)
          PsychTestResult.fromJson(item as Map<String, dynamic>),
      ],
      age: json['age'] as String?,
      sessionCount: json['session_count'] as int?,
    );
  }

  final List<DocumentSection> sections;

  final List<ExtractedDate> dates;
  final List<PsychTestResult> tests;
  final String? age;
  final int? sessionCount;

  Map<String, dynamic> toJson() => {
    'sections': [for (final section in sections) section.toJson()],
    'dates': [for (final date in dates) date.toJson()],
    'tests': [for (final test in tests) test.toJson()],
    'age': age,
    'session_count': sessionCount,
  };
}
