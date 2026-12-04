import 'package:shared_preferences/shared_preferences.dart';
import 'package:vizo_core/vizo_core.dart';

import '../application/app_settings_controller.dart';

/// [SettingsStorage] backed by the device's shared preferences.
class SharedPrefsSettingsStorage implements SettingsStorage {
  SharedPrefsSettingsStorage._(this._prefs);

  final SharedPreferencesWithCache _prefs;

  static Future<SharedPrefsSettingsStorage> create() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: SettingsKeys.all,
      ),
    );
    return SharedPrefsSettingsStorage._(prefs);
  }

  @override
  String? getString(String key) => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  @override
  Future<void> remove(String key) => _prefs.remove(key);
}
