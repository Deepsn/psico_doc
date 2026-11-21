import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// Persists the app settings on the device.
///
/// Settings contain no clinical data, so plain key-value storage is enough.
class SettingsStorage {
  static const _useLanguageModelKey = 'useLanguageModel';
  static const _languageModelSourceKey = 'languageModelSource';

  Future<AppSettings> load() async {
    final preferences = await SharedPreferences.getInstance();
    final source = preferences.getString(_languageModelSourceKey);
    return AppSettings(
      useLanguageModel: preferences.getBool(_useLanguageModelKey) ?? true,
      languageModelSource: LanguageModelSource.values.firstWhere(
        (value) => value.name == source,
        orElse: () => LanguageModelSource.onDevice,
      ),
    );
  }

  Future<void> save(AppSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_useLanguageModelKey, settings.useLanguageModel);
    await preferences.setString(
      _languageModelSourceKey,
      settings.languageModelSource.name,
    );
  }
}
