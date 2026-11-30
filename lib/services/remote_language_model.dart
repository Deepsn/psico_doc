import 'dart:async';

import 'package:ai_sdk_dart/ai_sdk_dart.dart';
import 'package:ai_sdk_openai/ai_sdk_openai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../nlp/semantic/text_generator.dart';

typedef ApiKeyProvider = FutureOr<String?> Function();

class RemoteLanguageModel implements TextGenerator {
  RemoteLanguageModel({
    required String url,
    required this.model,
    String? apiKey,
    ApiKeyProvider? apiKeyProvider,
    http.Client? httpClient,
  }) : baseUrl = _baseUrl(url),
       _apiKeyProvider = apiKeyProvider ?? (() => apiKey),
       _httpClient = httpClient ?? http.Client() {
    _provider = OpenAIProvider(
      baseUrl: baseUrl,
      credentialProvider: _apiKeyProvider,
    );
  }

  static const proxyFunctionName = 'ai-proxy';

  final String baseUrl;
  final String model;
  final ApiKeyProvider _apiKeyProvider;
  final http.Client _httpClient;
  late final OpenAIProvider _provider;

  static RemoteLanguageModel? fromEnv(SupabaseClient supabase) {
    final model = dotenv.maybeGet('AI_MODEL')?.trim() ?? '';
    if (model.isEmpty) return null;

    final directUrl = dotenv.maybeGet('AI_API_URL')?.trim() ?? '';
    if (directUrl.isNotEmpty) {
      return RemoteLanguageModel(
        url: directUrl,
        model: model,
        apiKey: dotenv.maybeGet('AI_API_KEY')?.trim(),
      );
    }

    final supabaseUrl = dotenv.maybeGet('SUPABASE_URL')?.trim() ?? '';
    if (supabaseUrl.isEmpty) return null;
    return RemoteLanguageModel(
      url: '${_baseUrl(supabaseUrl)}/functions/v1/$proxyFunctionName/v1',
      model: model,
      apiKeyProvider: () => _accessToken(supabase.auth),
    );
  }

  static Future<String?> _accessToken(GoTrueClient auth) async {
    final session = auth.currentSession;
    if (session == null) return null;
    if (!session.isExpired) return session.accessToken;
    final refreshed = await auth.refreshSession();
    return refreshed.session?.accessToken;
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
      final apiKey = await _apiKeyProvider();
      response = await _httpClient
          .get(
            uri,
            headers: {
              if (apiKey != null && apiKey.isNotEmpty)
                'Authorization': 'Bearer $apiKey',
            },
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw StateError('a IA em $host não respondeu a tempo');
    } catch (error) {
      throw StateError('não foi possível falar com a IA em $host: $error');
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw StateError('acesso à IA em $host negado; faça login novamente');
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
