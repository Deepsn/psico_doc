import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:psico_doc/controllers/gemma_model_controller.dart';
import 'package:psico_doc/controllers/settings_controller.dart';
import 'package:psico_doc/models/app_settings.dart';
import 'package:psico_doc/services/on_device_gemma.dart';
import 'package:psico_doc/services/remote_language_model.dart';
import 'package:psico_doc/services/settings_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SettingsController settings;
  final requests = <http.Request>[];

  RemoteLanguageModel remoteReturning(int statusCode) => RemoteLanguageModel(
    url: 'https://ai.example.com/v1/chat/completions',
    model: 'test-model',
    apiKey: 'secret',
    httpClient: MockClient((request) async {
      requests.add(request);
      return http.Response('{"data": []}', statusCode);
    }),
  );

  setUp(() async {
    requests.clear();
    SharedPreferences.setMockInitialValues({});
    settings = SettingsController(SettingsStorage());
    await settings.update(
      const AppSettings(languageModelSource: LanguageModelSource.onDevice),
    );
  });

  test('tests the url when the cloud source is selected', () async {
    final controller = GemmaModelController(
      OnDeviceGemma(),
      settings: settings,
      remote: remoteReturning(200),
    );
    expect(controller.isReady, isFalse);

    await settings.update(
      settings.settings.copyWith(
        languageModelSource: LanguageModelSource.cloud,
      ),
    );
    expect(controller.remoteStatus, RemoteModelStatus.checking);
    expect(controller.isReady, isFalse);

    await pumpEventQueue();
    expect(controller.remoteStatus, RemoteModelStatus.connected);
    expect(controller.isReady, isTrue);
    expect(requests.single.url.toString(), 'https://ai.example.com/v1/models');
    expect(requests.single.headers['Authorization'], 'Bearer secret');
  });

  test('sends the current token from the api key provider', () async {
    var token = 'first';
    final remote = RemoteLanguageModel(
      url: 'https://project.supabase.co/functions/v1/ai-proxy/v1',
      model: 'test-model',
      apiKeyProvider: () async => token,
      httpClient: MockClient((request) async {
        requests.add(request);
        return http.Response('{"data": []}', 200);
      }),
    );

    await remote.checkConnection();
    token = 'refreshed';
    await remote.checkConnection();

    expect(requests.map((request) => request.headers['Authorization']), [
      'Bearer first',
      'Bearer refreshed',
    ]);
    expect(
      requests.first.url.toString(),
      'https://project.supabase.co/functions/v1/ai-proxy/v1/models',
    );
  });

  test('is not ready when the url test fails', () async {
    final controller = GemmaModelController(
      OnDeviceGemma(),
      settings: settings,
      remote: remoteReturning(404),
    );

    await settings.update(
      settings.settings.copyWith(
        languageModelSource: LanguageModelSource.cloud,
      ),
    );
    await pumpEventQueue();

    expect(controller.remoteStatus, RemoteModelStatus.failed);
    expect(controller.remoteErrorMessage, contains('404'));
    expect(controller.isReady, isFalse);
  });
}
