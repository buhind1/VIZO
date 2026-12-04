import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

import '../features/settings/application/app_settings_controller.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'web_preview_frame.dart';

class VizoApp extends ConsumerWidget {
  const VizoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: VizoTheme.light(),
      darkTheme: VizoTheme.dark(),
      themeMode: settings.themeMode,
      // Arabic → RTL and English → LTR are applied automatically from the
      // locale by the localization delegates.
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: router,
      builder: (context, child) =>
          kIsWeb ? WebPreviewFrame(child: child!) : child!,
    );
  }
}
