import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/analyzed_report.dart';

class ReportCloudStorage {
  ReportCloudStorage(this._client);

  static const _table = 'reports';
  static const _columns =
      'id, title, analyzed_at, word_count, processing_ms, '
      'anonymization, structured_data, semantic_analysis';

  final SupabaseClient _client;

  String get _userId {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Nenhum usuário autenticado.');
    return user.id;
  }

  Future<List<AnalyzedReport>> fetchAll() async {
    final rows = await _client
        .from(_table)
        .select(_columns)
        .eq('user_id', _userId)
        .order('analyzed_at', ascending: false);
    return [for (final row in rows) AnalyzedReport.fromJson(_fromRow(row))];
  }

  Future<void> publish(AnalyzedReport report) async {
    await _client.from(_table).upsert({
      ..._toRow(report),
      'user_id': _userId,
      'published_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,id');
  }

  Future<void> delete(AnalyzedReport report) async {
    await _client
        .from(_table)
        .delete()
        .eq('user_id', _userId)
        .eq('id', report.id);
  }

  // The `reports` table has no `patient` column, so the patient travels
  // inside the `structured_data` jsonb to avoid a schema migration.
  static const _patientKey = 'patient';

  static Map<String, dynamic> _toRow(AnalyzedReport report) {
    final json = report.toJson();
    final patient = json.remove(_patientKey);
    return {
      ...json,
      'structured_data': {
        ...json['structured_data'] as Map<String, dynamic>,
        _patientKey: patient,
      },
    };
  }

  static Map<String, dynamic> _fromRow(Map<String, dynamic> row) {
    final structuredData = row['structured_data'] as Map<String, dynamic>;
    return {...row, _patientKey: structuredData[_patientKey]};
  }
}
