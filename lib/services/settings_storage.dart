import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

class SettingsStorage {
  static const _useLanguageModelKey = 'useLanguageModel';
  static const _languageModelSourceKey = 'languageModelSource';
  static const _syncPatientsKey = 'syncPatients';

  Future<AppSettings> load() async {
    final preferences = await SharedPreferences.getInstance();
    final source = preferences.getString(_languageModelSourceKey);
    return AppSettings(
      useLanguageModel: preferences.getBool(_useLanguageModelKey) ?? true,
      languageModelSource: LanguageModelSource.values.firstWhere(
        (value) => value.name == source,
        orElse: () => LanguageModelSource.onDevice,
      ),
      syncPatients: preferences.getBool(_syncPatientsKey) ?? false,
    );
  }

  Future<void> save(AppSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_useLanguageModelKey, settings.useLanguageModel);
    await preferences.setString(
      _languageModelSourceKey,
      settings.languageModelSource.name,
    );
    await preferences.setBool(_syncPatientsKey, settings.syncPatients);
  }
}
