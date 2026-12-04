import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vizo_core/vizo_core.dart';

import 'app/app.dart';
import 'core/providers.dart';
import 'features/settings/data/shared_prefs_settings_storage.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.fromEnvironment();
  if (config.hasBackend) {
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabasePublishableKey,
    );
  }

  final settingsStorage = await SharedPrefsSettingsStorage.create();

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        settingsStorageProvider.overrideWithValue(settingsStorage),
      ],
      child: const VizoApp(),
    ),
  );
}
