/// Small key-value store for device-local preferences (language, theme).
///
/// The mobile app backs this with `shared_preferences`; tests use
/// [InMemorySettingsStorage].
abstract interface class SettingsStorage {
  String? getString(String key);
  Future<void> setString(String key, String value);
  Future<void> remove(String key);
}

class InMemorySettingsStorage implements SettingsStorage {
  InMemorySettingsStorage([Map<String, String>? initial])
      : _values = {...?initial};

  final Map<String, String> _values;

  @override
  String? getString(String key) => _values[key];

  @override
  Future<void> setString(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _values.remove(key);
  }
}
