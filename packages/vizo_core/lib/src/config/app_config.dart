/// Which backend environment the app talks to.
enum AppEnvironment {
  dev,
  staging,
  prod;

  static AppEnvironment parse(String value) => AppEnvironment.values.firstWhere(
        (e) => e.name == value,
        orElse: () => AppEnvironment.dev,
      );
}

/// Build-time configuration, injected with
/// `--dart-define-from-file=env/<environment>.json`.
///
/// Only public values belong here. Secret keys (service role, payment
/// gateway secrets) must never be shipped inside the app.
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.supabaseUrl,
    required this.supabasePublishableKey,
  });

  factory AppConfig.fromEnvironment() {
    return AppConfig(
      environment: AppEnvironment.parse(
        const String.fromEnvironment('APP_ENV', defaultValue: 'dev'),
      ),
      supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
      supabasePublishableKey:
          const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
    );
  }

  final AppEnvironment environment;
  final String supabaseUrl;
  final String supabasePublishableKey;

  /// False when the app was started without backend settings, e.g. in a
  /// quick UI-only run. The app still starts, but backend features are off.
  bool get hasBackend =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  bool get isProduction => environment == AppEnvironment.prod;
}
