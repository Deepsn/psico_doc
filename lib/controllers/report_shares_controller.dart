import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/analyzed_report.dart';
import '../models/report_share.dart';
import '../services/report_share_service.dart';

typedef ShareResult = ({ReportShare? share, String? error});

class ReportSharesController extends ChangeNotifier {
  ReportSharesController(this._service);

  final ReportShareService? _service;
  List<ReportShare>? _shares;
  bool _isLoading = false;
  String? _loadError;
  int _loadRequest = 0;
  final Set<String> _creatingReportIds = {};
  final Set<String> _revokingTokens = {};

  bool get canShare => _service != null;

  bool get isLoaded => _shares != null;

  bool get isLoading => _isLoading;

  String? get loadError => _loadError;

  List<ReportShare> get shares => List.unmodifiable(_shares ?? const []);

  List<ReportShare> sharesFor(AnalyzedReport report) => [
    for (final share in shares)
      if (share.reportId == report.id) share,
  ];

  bool isCreating(AnalyzedReport report) =>
      _creatingReportIds.contains(report.id);

  bool isRevoking(ReportShare share) => _revokingTokens.contains(share.token);

  Uri linkFor(ReportShare share) => _service!.linkFor(share);

  Future<void> load() async {
    final service = _service;
    if (service == null) return;
    final request = ++_loadRequest;
    _isLoading = true;
    _loadError = null;
    notifyListeners();

    try {
      final shares = await service.fetchAll();
      if (request != _loadRequest) return;
      _shares = shares;
    } catch (_) {
      if (request != _loadRequest) return;
      _loadError = 'Não foi possível carregar os links compartilhados.';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<ShareResult> create(
    AnalyzedReport report,
    ShareValidity validity,
  ) async {
    final service = _service;
    if (service == null) {
      return (share: null, error: 'Compartilhamento indisponível.');
    }
    if (!_creatingReportIds.add(report.id)) return (share: null, error: null);
    notifyListeners();

    try {
      final share = await service.create(report, validity);
      if (_shares case final shares?) _shares = [share, ...shares];
      return (share: share, error: null);
    } on PostgrestException catch (error) {
      return (
        share: null,
        error: 'Não foi possível gerar o link: ${error.message}',
      );
    } catch (_) {
      return (
        share: null,
        error: 'Não foi possível gerar o link. Verifique sua conexão.',
      );
    } finally {
      _creatingReportIds.remove(report.id);
      notifyListeners();
    }
  }

  Future<String?> revoke(ReportShare share) async {
    final service = _service;
    if (service == null) return 'Compartilhamento indisponível.';
    if (!_revokingTokens.add(share.token)) return null;
    notifyListeners();

    try {
      await service.revoke(share);
      _shares?.removeWhere((saved) => saved.token == share.token);
      return null;
    } catch (_) {
      return 'Não foi possível revogar o link. Verifique sua conexão.';
    } finally {
      _revokingTokens.remove(share.token);
      notifyListeners();
    }
  }

  Future<String?> revokeAllFor(AnalyzedReport report) async {
    final service = _service;
    if (service == null || sharesFor(report).isEmpty) return null;

    try {
      await service.revokeAllFor(report);
      _shares?.removeWhere((share) => share.reportId == report.id);
      notifyListeners();
      return null;
    } catch (_) {
      return 'Não foi possível revogar os links compartilhados deste laudo.';
    }
  }

  void clear() {
    _loadRequest++;
    _shares = null;
    _isLoading = false;
    _loadError = null;
    _creatingReportIds.clear();
    _revokingTokens.clear();
    notifyListeners();
  }
}
