import 'anonymization.dart';
import 'patient.dart';
import 'semantic_analysis.dart';
import 'structured_data.dart';

class AnalyzedReport {
  const AnalyzedReport({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.anonymization,
    required this.structuredData,
    required this.semanticAnalysis,
    required this.wordCount,
    required this.processingTime,
    this.patient,
  });

  factory AnalyzedReport.fromJson(Map<String, dynamic> json) {
    return AnalyzedReport(
      id: json['id'] as String,
      title: json['title'] as String,
      createdAt: DateTime.parse(json['analyzed_at'] as String).toLocal(),
      anonymization: AnonymizationResult.fromJson(
        json['anonymization'] as Map<String, dynamic>,
      ),
      structuredData: StructuredData.fromJson(
        json['structured_data'] as Map<String, dynamic>,
      ),
      semanticAnalysis: SemanticAnalysis.fromJson(
        json['semantic_analysis'] as Map<String, dynamic>,
      ),
      wordCount: json['word_count'] as int,
      processingTime: Duration(milliseconds: json['processing_ms'] as int),
      patient: normalizePatientName(json['patient'] as String?),
    );
  }

  final String id;
  final String title;
  final DateTime createdAt;
  final AnonymizationResult anonymization;
  final StructuredData structuredData;
  final SemanticAnalysis semanticAnalysis;
  final int wordCount;
  final Duration processingTime;
  final String? patient;

  String get anonymizedText => anonymization.text;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'analyzed_at': createdAt.toUtc().toIso8601String(),
    'anonymization': anonymization.toJson(),
    'structured_data': structuredData.toJson(),
    'semantic_analysis': semanticAnalysis.toJson(),
    'word_count': wordCount,
    'processing_ms': processingTime.inMilliseconds,
    'patient': patient,
  };
}
