import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/analyzed_report.dart';
import '../models/client_filter.dart';
import '../models/dashboard_summary.dart';
import '../nlp/analysis_pipeline.dart';
import '../models/semantic_analysis.dart';
import '../nlp/semantic/gemma_semantic_analyzer.dart';
import '../services/report_cloud_storage.dart';
import 'gemma_model_controller.dart';
import 'settings_controller.dart';

class ReportsController extends ChangeNotifier {
  ReportsController({
    required SettingsController settings,
    required this._gemmaModel,
    this._cloud,
  }) : _settingsController = settings;

  final SettingsController _settingsController;
  final GemmaModelController _gemmaModel;
  final ReportCloudStorage? _cloud;
  final List<AnalyzedReport> _reports = [];
  final Set<String> _publishedIds = {};
  final Set<String> _publishingIds = {};
  PipelineStage? _currentStage;
  bool _isSyncing = false;
  String? _syncError;
  int _syncRequest = 0;
  ClientFilter _clientFilter = const ClientFilter.all();

  List<AnalyzedReport> get reports => List.unmodifiable(_reports);

  DashboardSummary get summary => DashboardSummary.fromReports(_reports);

  List<String> get clients {
    final names = {
      for (final report in _reports)
        if (report.client != null) report.client!,
    }.toList();
    names.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return names;
  }

  int reportCountFor(ClientFilter filter) =>
      _reports.where(filter.matches).length;

  bool get hasReportsWithoutClient =>
      _reports.any((report) => report.client == null);

  ClientFilter get clientFilter {
    final filter = _clientFilter;
    final stillExists = switch (filter) {
      AllClients() => true,
      WithoutClient() => hasReportsWithoutClient,
      SingleClient(:final client) => clients.contains(client),
    };
    return stillExists ? filter : const ClientFilter.all();
  }

  void selectClient(ClientFilter filter) {
    if (_clientFilter == filter) return;
    _clientFilter = filter;
    notifyListeners();
  }

  List<AnalyzedReport> get scopedReports {
    final filter = clientFilter;
    return List.unmodifiable(_reports.where(filter.matches));
  }

  DashboardSummary get scopedSummary =>
      DashboardSummary.fromReports(scopedReports);

  bool get isAnalyzing => _currentStage != null;

  PipelineStage? get currentStage => _currentStage;

  bool get canPublish => _cloud != null;

  bool get isSyncing => _isSyncing;

  String? get syncError => _syncError;

  bool isPublished(AnalyzedReport report) => _publishedIds.contains(report.id);

  bool isPublishing(AnalyzedReport report) =>
      _publishingIds.contains(report.id);

  Future<void> loadPublished() async {
    final cloud = _cloud;
    if (cloud == null) return;
    final request = ++_syncRequest;
    _isSyncing = true;
    _syncError = null;
    notifyListeners();

    try {
      final published = await cloud.fetchAll();
      if (request != _syncRequest) return;
      final localIds = {for (final report in _reports) report.id};
      _reports
        ..addAll(published.where((report) => !localIds.contains(report.id)))
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _publishedIds.addAll(published.map((report) => report.id));
    } catch (_) {
      if (request != _syncRequest) return;
      _syncError = 'Não foi possível carregar os laudos publicados.';
    }
    _isSyncing = false;
    notifyListeners();
  }

  Future<String?> publish(AnalyzedReport report) async {
    final cloud = _cloud;
    if (cloud == null) return 'Publicação na nuvem indisponível.';
    if (!_publishingIds.add(report.id)) return null;
    notifyListeners();

    try {
      await cloud.publish(report);
      _publishedIds.add(report.id);
      return null;
    } on PostgrestException catch (error) {
      return 'Não foi possível publicar o laudo: ${error.message}';
    } catch (_) {
      return 'Não foi possível publicar o laudo. Verifique sua conexão.';
    } finally {
      _publishingIds.remove(report.id);
      notifyListeners();
    }
  }

  Future<AnalyzedReport> analyze({
    required String title,
    required String text,
    String? client,
  }) async {
    try {
      final report = await _buildPipeline().run(
        title: title,
        rawText: text,
        client: client,
        onStageStarted: (stage) {
          _currentStage = stage;
          notifyListeners();
        },
      );
      _reports.insert(0, report);
      return report;
    } finally {
      _currentStage = null;
      notifyListeners();
    }
  }

  Future<String?> remove(AnalyzedReport report) async {
    final cloud = _cloud;
    if (cloud != null && isPublished(report)) {
      try {
        await cloud.delete(report);
      } catch (_) {
        return 'Não foi possível excluir o laudo da nuvem.';
      }
      _publishedIds.remove(report.id);
    }
    _reports.remove(report);
    notifyListeners();
    return null;
  }

  void clear() {
    _syncRequest++;
    _isSyncing = false;
    _syncError = null;
    _clientFilter = const ClientFilter.all();
    _reports.clear();
    _publishedIds.clear();
    _publishingIds.clear();
    notifyListeners();
  }

  bool get usesLanguageModel =>
      _settingsController.settings.useLanguageModel && _gemmaModel.isReady;

  AnalysisPipeline _buildPipeline() {
    if (!usesLanguageModel) return AnalysisPipeline();

    return AnalysisPipeline(
      languageModelAnalyzer: GemmaSemanticAnalyzer(
        generator: _gemmaModel.generator,
        modelName: _gemmaModel.modelName,
        engine: _gemmaModel.isRemote
            ? AnalysisEngine.remote
            : AnalysisEngine.gemma,
      ),
    );
  }
}
