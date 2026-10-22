import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

import '../nlp/semantic/text_generator.dart';

/// Runs a Gemma model inside the app with flutter_edge_ai (LiteRT-LM engine).
///
/// The model file is downloaded once, stored on the device and loaded into
/// memory on first use. Reports are processed entirely on the device.
class OnDeviceGemma implements TextGenerator {
  static const modelName = 'Gemma 4 E2B';
  static const downloadSize = kIsWeb ? '2,0 GB' : '2,6 GB';

  /// Gemma 4 E2B needs no Hugging Face token. Web uses its own build.
  static const _fileName = kIsWeb
      ? 'gemma-4-E2B-it-web.litertlm'
      : 'gemma-4-E2B-it.litertlm';
  static const _downloadUrl =
      'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm'
      '/resolve/main/$_fileName';

  /// Context window: system instruction + report + answer, in tokens.
  static const _contextTokens = 4096;
  static const _maxAnswerTokens = 1024;

  /// Portuguese averages a bit more than 3 characters per token, so this
  /// estimate errs on the safe side.
  static const _charactersPerToken = 3;

  InferenceModel? _model;

  /// Registers the LiteRT-LM engine. Call once, before using the model.
  static Future<void> initialize() {
    return FlutterEdgeAi.initialize(
      inferenceEngines: const [LiteRtLmEngine()],
      // The web model is about 2 GB, too big for the browser's Cache API.
      webStorageMode: WebStorageMode.streaming,
    );
  }

  Future<bool> isInstalled() => FlutterEdgeAi.isModelInstalled(_fileName);

  /// Downloads the model (skipped when already on disk) and makes it active.
  Future<void> install({
    void Function(int percent)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final installation =
        FlutterEdgeAi.installModel(
          modelType: ModelType.gemma4,
          fileType: ModelFileType.litertlm,
        ).fromNetwork(
          _downloadUrl,
          // Android stops background downloads after 9 minutes, and Hugging Face
          // downloads cannot resume. A foreground service (with a progress
          // notification) lifts that limit for the 2.6 GB file.
          foreground: true,
        );
    if (onProgress != null) installation.withProgress(onProgress);
    if (cancelToken != null) installation.withCancelToken(cancelToken);
    await installation.install();
  }

  Future<void> uninstall() async {
    await _model?.close();
    _model = null;
    await FlutterEdgeAi.uninstallModel(_fileName);
  }

  /// The hardware the model actually runs on (GPU or CPU), once loaded.
  PreferredBackend? get activeBackend => _model?.activeBackend;

  @override
  Future<String> generate({
    required String systemInstruction,
    required String prompt,
  }) async {
    final promptTokens =
        (systemInstruction.length + prompt.length) ~/ _charactersPerToken;
    if (promptTokens + _maxAnswerTokens > _contextTokens) {
      // Better to refuse than to let the model silently ignore part of it.
      throw StateError('o texto é longo demais para o modelo no dispositivo');
    }

    final model = await _loadModel();
    final session = await model.createSession(
      systemInstruction: systemInstruction,
      maxOutputTokens: _maxAnswerTokens,
      // The default topK of 1 is greedy decoding: the same report always
      // gets the same summary, which suits clinical use.
    );
    try {
      await session.addQueryChunk(Message(text: prompt, isUser: true));
      return await session.getResponse();
    } finally {
      await session.close();
    }
  }

  Future<InferenceModel> _loadModel() async {
    // After an app restart the model is on disk but may not be active yet;
    // install() then only activates it, without downloading again.
    if (!FlutterEdgeAi.hasActiveModel()) await install();

    return _model ??= await FlutterEdgeAi.getActiveModel(
      maxTokens: _contextTokens,
      // Half precision on the GPU can copy digits wrongly from long prompts.
      // Reports carry dates and test scores, so use full precision.
      activationDataType: ActivationDataType.float32,
    );
  }
}
