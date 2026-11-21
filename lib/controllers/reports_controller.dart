import 'package:flutter/foundation.dart';

import '../models/analyzed_report.dart';
import '../models/dashboard_summary.dart';
import '../nlp/analysis_pipeline.dart';
import '../nlp/semantic/gemma_semantic_analyzer.dart';
import '../models/semantic_analysis.dart';
import 'gemma_model_controller.dart';
import 'settings_controller.dart';

/// Runs analyses and keeps the analyzed reports.
///
/// Reports live in memory only: no clinical data is written to disk, and
/// only the anonymized version of each report is kept.
class ReportsController extends ChangeNotifier {
  ReportsController({
    required SettingsController settings,
    required this._gemmaModel,
  }) : _settingsController = settings;

  final SettingsController _settingsController;
  final GemmaModelController _gemmaModel;
  final List<AnalyzedReport> _reports = [];
  PipelineStage? _currentStage;

  /// Most recent first.
  List<AnalyzedReport> get reports => List.unmodifiable(_reports);

  DashboardSummary get summary => DashboardSummary.fromReports(_reports);

  bool get isAnalyzing => _currentStage != null;

  /// The stage running right now, or null when idle.
  PipelineStage? get currentStage => _currentStage;

  Future<AnalyzedReport> analyze({
    required String title,
    required String text,
  }) async {
    try {
      final report = await _buildPipeline().run(
        title: title,
        rawText: text,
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

  void remove(AnalyzedReport report) {
    _reports.remove(report);
    notifyListeners();
  }

  void clear() {
    _reports.clear();
    notifyListeners();
  }

  /// True when the language model is enabled and ready: the hosted API is
  /// configured, or Gemma is on the device.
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
