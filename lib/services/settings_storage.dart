import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// Persists the app settings on the device.
///
/// Settings contain no clinical data, so plain key-value storage is enough.
class SettingsStorage {
  static const _useLanguageModelKey = 'useLanguageModel';

  Future<AppSettings> load() async {
    final preferences = await SharedPreferences.getInstance();
    return AppSettings(
      useLanguageModel: preferences.getBool(_useLanguageModelKey) ?? true,
    );
  }

  Future<void> save(AppSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_useLanguageModelKey, settings.useLanguageModel);
  }
}
