import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/analyzed_report.dart';
import '../models/report_share.dart';

class ReportShareService {
  ReportShareService(this._client, {required String baseUrl})
    : _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), '');

  static ReportShareService? fromEnv(SupabaseClient client) {
    final baseUrl = dotenv.maybeGet('SHARE_BASE_URL')?.trim() ?? '';
    final uri = Uri.tryParse(baseUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
    return ReportShareService(client, baseUrl: baseUrl);
  }

  static const _table = 'report_shares';
  static const _columns =
      'token, report_id, created_at, expires_at, title:content->>title';

  final SupabaseClient _client;
  final String _baseUrl;

  String get _userId {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Nenhum usuário autenticado.');
    return user.id;
  }

  Uri linkFor(ReportShare share) => Uri.parse('$_baseUrl/laudo/${share.token}');

  Future<List<ReportShare>> fetchAll() async {
    final rows = await _client
        .from(_table)
        .select(_columns)
        .eq('user_id', _userId)
        .order('created_at', ascending: false);
    return [for (final row in rows) ReportShare.fromJson(row)];
  }

  Future<ReportShare> create(
    AnalyzedReport report,
    ShareValidity validity,
  ) async {
    final row = await _client
        .from(_table)
        .insert({
          'report_id': report.id,
          'content': sharedReportContent(report),
          'expires_at': DateTime.now()
              .add(validity.duration)
              .toUtc()
              .toIso8601String(),
        })
        .select(_columns)
        .single();
    return ReportShare.fromJson(row);
  }

  Future<void> revoke(ReportShare share) async {
    await _client
        .from(_table)
        .delete()
        .eq('user_id', _userId)
        .eq('token', share.token);
  }

  Future<void> revokeAllFor(AnalyzedReport report) async {
    await _client
        .from(_table)
        .delete()
        .eq('user_id', _userId)
        .eq('report_id', report.id);
  }
}
