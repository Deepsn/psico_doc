import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';

import '../services/on_device_gemma.dart';

enum GemmaModelStatus { checking, notInstalled, downloading, installed, failed }

/// Manages the on-device Gemma model: download, cancellation and removal.
class GemmaModelController extends ChangeNotifier {
  GemmaModelController(this.gemma);

  final OnDeviceGemma gemma;

  GemmaModelStatus _status = GemmaModelStatus.checking;
  int _downloadProgress = 0;
  String? _errorMessage;
  CancelToken? _cancelToken;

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

  void _setStatus(GemmaModelStatus status, [String? errorMessage]) {
    _status = status;
    _errorMessage = errorMessage;
    notifyListeners();
  }
}
