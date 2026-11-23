import 'dart:async';

import 'package:ai_sdk_dart/ai_sdk_dart.dart';
import 'package:ai_sdk_openai/ai_sdk_openai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../nlp/semantic/text_generator.dart';

class RemoteLanguageModel implements TextGenerator {
  RemoteLanguageModel({
    required String url,
    required this.model,
    String? apiKey,
    http.Client? httpClient,
  }) : baseUrl = _baseUrl(url),
       _apiKey = apiKey ?? '',
       _httpClient = httpClient ?? http.Client(),
       _provider = OpenAIProvider(baseUrl: _baseUrl(url), apiKey: apiKey ?? '');

  final String baseUrl;
  final String model;
  final String _apiKey;
  final http.Client _httpClient;
  final OpenAIProvider _provider;

  static RemoteLanguageModel? fromEnv() {
    final url = dotenv.maybeGet('AI_API_URL')?.trim() ?? '';
    final model = dotenv.maybeGet('AI_MODEL')?.trim() ?? '';
    if (url.isEmpty || model.isEmpty) return null;
    return RemoteLanguageModel(url: url, model: model);
  }

  static String _baseUrl(String url) => url
      .replaceAll(RegExp(r'/+$'), '')
      .replaceAll(RegExp(r'/chat/completions$'), '');

  String get host => Uri.tryParse(baseUrl)?.host ?? baseUrl;

  Future<void> checkConnection() async {
    final uri = Uri.tryParse('$baseUrl/models');
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw StateError('a URL da IA é inválida: $baseUrl');
    }

    final http.Response response;
    try {
      response = await _httpClient
          .get(
            uri,
            headers: {
              if (_apiKey.isNotEmpty) 'Authorization': 'Bearer $_apiKey',
            },
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw StateError('a IA em $host não respondeu a tempo');
    } catch (error) {
      throw StateError('não foi possível falar com a IA em $host: $error');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'a IA em $host respondeu com erro ${response.statusCode}',
      );
    }
  }

  @override
  Future<String> generate({
    required String systemInstruction,
    required String prompt,
  }) async {
    final String text;
    try {
      final result = await generateText(
        // Chat completions (not the Responses API), which every
        // OpenAI-compatible server implements.
        model: _provider.chat(model),
        system: systemInstruction,
        prompt: prompt,
        temperature: 0,
        maxRetries: 2,
        timeout: const TimeoutConfiguration(total: Duration(minutes: 2)),
      );
      text = result.text;
    } on AiApiCallError catch (error) {
      throw StateError(
        'a IA respondeu com erro ${error.statusCode ?? '?'}: ${error.message}',
      );
    } on AiSdkError catch (error) {
      throw StateError('não foi possível falar com a IA: ${error.message}');
    }

    if (text.trim().isEmpty) {
      throw const FormatException('a IA não retornou nenhum texto');
    }
    return text;
  }

  void dispose() {
    _httpClient.close();
    _provider.dispose();
  }
}
