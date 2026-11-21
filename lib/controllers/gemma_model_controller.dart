import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';

import '../models/app_settings.dart';
import '../nlp/semantic/text_generator.dart';
import '../services/on_device_gemma.dart';
import '../services/remote_language_model.dart';
import 'settings_controller.dart';

enum GemmaModelStatus { checking, notInstalled, downloading, installed, failed }

/// Manages the language model: the on-device Gemma (download, cancellation
/// and removal) and, when `AI_API_URL` is set in `.env`, a hosted model.
/// The user picks one of them in the settings.
class GemmaModelController extends ChangeNotifier {
  GemmaModelController(this.gemma, {required this._settings, this.remote}) {
    // Switching between Gemma and the cloud changes what this controller
    // reports, so listeners must rebuild.
    _settings.addListener(notifyListeners);
  }

  final OnDeviceGemma gemma;
  final SettingsController _settings;

  /// The hosted model configured in `.env`, or null when there is none.
  final RemoteLanguageModel? remote;

  /// True when `AI_API_URL` is set, so the cloud can be selected.
  bool get isRemoteAvailable => remote != null;

  /// True when the user chose the cloud and it is configured.
  bool get isRemote =>
      isRemoteAvailable &&
      _settings.settings.languageModelSource == LanguageModelSource.cloud;

  /// The model that runs the prompts.
  TextGenerator get generator => isRemote ? remote! : gemma;

  String get modelName => isRemote ? remote!.model : OnDeviceGemma.modelName;

  /// True when prompts can run: the cloud is selected or Gemma is installed.
  bool get isReady => isRemote || isInstalled;

  GemmaModelStatus _status = GemmaModelStatus.checking;
  int _downloadProgress = 0;
  String? _errorMessage;
  CancelToken? _cancelToken;

  /// State of the on-device Gemma model.
  GemmaModelStatus get status => _status;
  bool get isInstalled => _status == GemmaModelStatus.installed;

  /// Download progress, from 0 to 100.
  int get downloadProgress => _downloadProgress;

  /// Explains the last failure, when [status] is [GemmaModelStatus.failed].
  String? get errorMessage => _errorMessage;

  /// Registers the engine and checks whether the model is already on disk.
  Future<void> initialize() async {
    try {
      await OnDeviceGemma.initialize();
      await refresh();
    } catch (error) {
      _setStatus(
        GemmaModelStatus.failed,
        'O Gemma não está disponível neste dispositivo: $error',
      );
    }
  }

  Future<void> refresh() async {
    final installed = await gemma.isInstalled();
    _setStatus(
      installed ? GemmaModelStatus.installed : GemmaModelStatus.notInstalled,
    );
  }

  Future<void> download() async {
    final cancelToken = _cancelToken = CancelToken();
    _downloadProgress = 0;
    _setStatus(GemmaModelStatus.downloading);

    try {
      await gemma.install(
        cancelToken: cancelToken,
        onProgress: (percent) {
          _downloadProgress = percent;
          notifyListeners();
        },
      );
      _setStatus(GemmaModelStatus.installed);
    } on DownloadCancelledException {
      _setStatus(GemmaModelStatus.notInstalled);
    } catch (error) {
      _setStatus(
        GemmaModelStatus.failed,
        'Não foi possível baixar o modelo: $error',
      );
    } finally {
      _cancelToken = null;
    }
  }

  void cancelDownload() => _cancelToken?.cancel('Cancelado pelo usuário');

  Future<void> remove() async {
    try {
      await gemma.uninstall();
      _setStatus(GemmaModelStatus.notInstalled);
    } catch (error) {
      _setStatus(
        GemmaModelStatus.failed,
        'Não foi possível remover o modelo: $error',
      );
    }
  }

  @override
  void dispose() {
    _settings.removeListener(notifyListeners);
    remote?.dispose();
    super.dispose();
  }

  void _setStatus(GemmaModelStatus status, [String? errorMessage]) {
    _status = status;
    _errorMessage = errorMessage;
    notifyListeners();
  }
}
