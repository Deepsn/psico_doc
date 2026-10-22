import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../services/settings_storage.dart';

/// Holds the app settings and saves every change.
class SettingsController extends ChangeNotifier {
  SettingsController(this._storage);

  final SettingsStorage _storage;

  AppSettings _settings = const AppSettings();

  AppSettings get settings => _settings;

  Future<void> load() async {
    _settings = await _storage.load();
    notifyListeners();
  }

  Future<void> update(AppSettings settings) async {
    _settings = settings;
    notifyListeners();
    await _storage.save(settings);
  }
}
