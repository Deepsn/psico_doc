import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';

import '../models/app_settings.dart';
import '../nlp/semantic/text_generator.dart';
import '../services/on_device_gemma.dart';
import '../services/remote_language_model.dart';
import 'settings_controller.dart';

enum GemmaModelStatus { checking, notInstalled, downloading, installed, failed }

enum RemoteModelStatus { unchecked, checking, connected, failed }

class GemmaModelController extends ChangeNotifier {
  GemmaModelController(this.gemma, {required this._settings, this.remote}) {
    _wasRemote = isRemote;
    _settings.addListener(_onSettingsChanged);
  }

  final OnDeviceGemma gemma;
  final SettingsController _settings;

  final RemoteLanguageModel? remote;

  bool get isRemoteAvailable => remote != null;

  bool get isRemote =>
      isRemoteAvailable &&
      _settings.settings.languageModelSource == LanguageModelSource.cloud;

  TextGenerator get generator => isRemote ? remote! : gemma;

  String get modelName => isRemote ? remote!.model : OnDeviceGemma.modelName;

  bool get isReady => isRemote ? isRemoteConnected : isInstalled;

  GemmaModelStatus _status = GemmaModelStatus.checking;
  int _downloadProgress = 0;
  String? _errorMessage;
  CancelToken? _cancelToken;

  late bool _wasRemote;
  RemoteModelStatus _remoteStatus = RemoteModelStatus.unchecked;
  String? _remoteErrorMessage;
  int _remoteCheckId = 0;

  RemoteModelStatus get remoteStatus => _remoteStatus;
  bool get isRemoteConnected => _remoteStatus == RemoteModelStatus.connected;

  String? get remoteErrorMessage => _remoteErrorMessage;

  Future<void> checkRemote() async {
    final remote = this.remote;
    if (remote == null) return;

    final checkId = ++_remoteCheckId;
    _setRemoteStatus(RemoteModelStatus.checking);
    try {
      await remote.checkConnection();
      if (checkId == _remoteCheckId) {
        _setRemoteStatus(RemoteModelStatus.connected);
      }
    } catch (error) {
      if (checkId == _remoteCheckId) {
        _setRemoteStatus(
          RemoteModelStatus.failed,
          'Não foi possível conectar à IA na nuvem: $error',
        );
      }
    }
  }

  void _onSettingsChanged() {
    final switchedToRemote = isRemote && !_wasRemote;
    _wasRemote = isRemote;
    notifyListeners();
    if (switchedToRemote) checkRemote();
  }

  void _setRemoteStatus(RemoteModelStatus status, [String? errorMessage]) {
    _remoteStatus = status;
    _remoteErrorMessage = errorMessage;
    notifyListeners();
  }

  GemmaModelStatus get status => _status;
  bool get isInstalled => _status == GemmaModelStatus.installed;

  int get downloadProgress => _downloadProgress;

  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    if (isRemote) unawaited(checkRemote());
    try {
      await OnDeviceGemma.initialize();
      await refresh();
    } catch (error) {
      _setStatus(
        GemmaModelStatus.failed,
        'A IA no dispositivo não está disponível neste dispositivo: $error',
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
    _settings.removeListener(_onSettingsChanged);
    remote?.dispose();
    super.dispose();
  }

  void _setStatus(GemmaModelStatus status, [String? errorMessage]) {
    _status = status;
    _errorMessage = errorMessage;
    notifyListeners();
  }
}
