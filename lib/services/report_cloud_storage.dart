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
    return [for (final row in rows) AnalyzedReport.fromJson(row)];
  }

  Future<void> publish(AnalyzedReport report) async {
    await _client.from(_table).upsert({
      ...report.toJson(),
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
}
