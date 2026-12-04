import '../../../l10n/app_localizations.dart';
import '../data/auth_repository.dart';

/// User-facing text for an auth error.
String authErrorMessage(AppLocalizations l10n, Object error) {
  if (error is AuthFailure) {
    return switch (error.kind) {
      AuthFailureKind.invalidEmail => l10n.errorInvalidEmail,
      AuthFailureKind.weakPassword => l10n.errorWeakPassword,
      AuthFailureKind.invalidCredentials => l10n.errorInvalidCredentials,
      AuthFailureKind.emailNotConfirmed => l10n.errorEmailNotConfirmed,
      AuthFailureKind.emailInUse => l10n.errorEmailInUse,
      AuthFailureKind.invalidCode => l10n.errorInvalidCode,
      AuthFailureKind.tooManyRequests => l10n.errorTooManyRequests,
      AuthFailureKind.providerNotReady => l10n.providerComingSoon,
      AuthFailureKind.unknown => l10n.errorGeneric,
    };
  }
  return l10n.errorGeneric;
}
