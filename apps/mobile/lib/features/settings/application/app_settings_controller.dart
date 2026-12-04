import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';

abstract final class SettingsKeys {
  static const locale = 'locale';
  static const themeMode = 'theme_mode';
  static const Set<String> all = {locale, themeMode};
}

/// Languages the app ships with. Arabic is the default.
const supportedLanguageCodes = ['ar', 'en'];

class AppSettings {
  const AppSettings({required this.locale, required this.themeMode});

  final Locale locale;
  final ThemeMode themeMode;

  AppSettings copyWith({Locale? locale, ThemeMode? themeMode}) => AppSettings(
        locale: locale ?? this.locale,
        themeMode: themeMode ?? this.themeMode,
      );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.locale == locale &&
      other.themeMode == themeMode;

  @override
  int get hashCode => Object.hash(locale, themeMode);
}

/// Device-local preferences: language and theme.
class AppSettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final storage = ref.watch(settingsStorageProvider);
    final savedLanguage = storage.getString(SettingsKeys.locale);
    final savedTheme = storage.getString(SettingsKeys.themeMode);

    return AppSettings(
      locale: Locale(
        supportedLanguageCodes.contains(savedLanguage) ? savedLanguage! : 'ar',
      ),
      themeMode: ThemeMode.values.asNameMap()[savedTheme] ?? ThemeMode.system,
    );
  }

  Future<void> setLanguage(String languageCode) async {
    if (!supportedLanguageCodes.contains(languageCode)) return;
    state = state.copyWith(locale: Locale(languageCode));
    await ref
        .read(settingsStorageProvider)
        .setString(SettingsKeys.locale, languageCode);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await ref
        .read(settingsStorageProvider)
        .setString(SettingsKeys.themeMode, mode.name);
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(
  AppSettingsController.new,
);
