import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vizo_core/vizo_core.dart';

/// Why an auth action failed, in terms the UI can explain.
enum AuthFailureKind {
  invalidEmail,
  weakPassword,
  invalidCredentials,
  emailNotConfirmed,
  emailInUse,
  invalidCode,
  tooManyRequests,
  providerNotReady,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure(this.kind);

  final AuthFailureKind kind;

  @override
  String toString() => 'AuthFailure($kind)';
}

enum SocialProvider { apple, google }

/// Email + password accounts (with a 6-digit code to confirm the email and
/// to reset a forgotten password), plus Apple and Google sign-in.
abstract interface class AuthRepository {
  /// Emits the current user immediately, then every change.
  Stream<AppUser?> authStateChanges();

  /// Creates the account. Returns true when a 6-digit confirmation code was
  /// emailed, or false when the account is ready and already signed in
  /// (email confirmation switched off in Supabase).
  Future<bool> signUp({required String email, required String password});
  Future<void> confirmSignUp({required String email, required String code});
  Future<void> resendSignUpCode(String email);

  Future<void> signIn({required String email, required String password});

  /// Emails a 6-digit code for choosing a new password.
  Future<void> sendPasswordResetCode(String email);

  /// Checks the code, sets the new password and signs the user in.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  Future<void> signInWith(SocialProvider provider);
  Future<void> signOut();

  /// Permanently deletes the signed-in account and its data.
  Future<void> deleteAccount();
}

/// The signed-in user's own `profiles` row.
abstract interface class ProfileRepository {
  Future<UserProfile?> fetchMyProfile();
  Future<void> updateMyProfile({String? fullName, String? phone});
  Future<void> becomePhotographer(String displayName);
}

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String normalizeEmail(String email) => email.trim().toLowerCase();

bool isValidEmail(String email) => _emailPattern.hasMatch(email.trim());

/// At least 8 characters.
const minPasswordLength = 8;

bool isValidPassword(String password) => password.length >= minPasswordLength;

// -----------------------------------------------------------------------------
// Supabase
// -----------------------------------------------------------------------------

class SupabaseAuthRepository implements AuthRepository, ProfileRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  /// Deep link the app opens after Apple/Google sign-in on a phone.
  static const mobileRedirect = 'ae.vizo.app://login-callback';

  AppUser? _toAppUser(User? user) =>
      user == null ? null : AppUser(id: user.id, email: user.email);

  @override
  Stream<AppUser?> authStateChanges() =>
      _client.auth.onAuthStateChange.map((s) => _toAppUser(s.session?.user));

  Future<T> _guard<T>(Future<T> Function() action, {AuthFailureKind? fallback}) async {
    try {
      return await action();
    } on AuthException catch (e) {
      throw AuthFailure(_kindFor(e, fallback: fallback));
    }
  }

  @override
  Future<bool> signUp({required String email, required String password}) async {
    _checkEmail(email);
    if (!isValidPassword(password)) {
      throw const AuthFailure(AuthFailureKind.weakPassword);
    }
    final response = await _guard(() => _client.auth
        .signUp(email: normalizeEmail(email), password: password));
    return response.session == null;
  }

  @override
  Future<void> confirmSignUp({required String email, required String code}) =>
      _guard(
        () => _client.auth.verifyOTP(
          email: normalizeEmail(email),
          token: code.trim(),
          type: OtpType.email,
        ),
        fallback: AuthFailureKind.invalidCode,
      );

  @override
  Future<void> resendSignUpCode(String email) => _guard(
        () => _client.auth
            .resend(type: OtpType.signup, email: normalizeEmail(email)),
      );

  @override
  Future<void> signIn({required String email, required String password}) {
    _checkEmail(email);
    return _guard(
      () => _client.auth.signInWithPassword(
        email: normalizeEmail(email),
        password: password,
      ),
      fallback: AuthFailureKind.invalidCredentials,
    );
  }

  @override
  Future<void> sendPasswordResetCode(String email) {
    _checkEmail(email);
    return _guard(
      () => _client.auth.resetPasswordForEmail(normalizeEmail(email)),
    );
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    if (!isValidPassword(newPassword)) {
      throw const AuthFailure(AuthFailureKind.weakPassword);
    }
    await _guard(
      () => _client.auth.verifyOTP(
        email: normalizeEmail(email),
        token: code.trim(),
        type: OtpType.recovery,
      ),
      fallback: AuthFailureKind.invalidCode,
    );
    await _guard(
      () => _client.auth.updateUser(UserAttributes(password: newPassword)),
    );
  }

  @override
  Future<void> signInWith(SocialProvider provider) => _guard(
        () => _client.auth.signInWithOAuth(
          provider == SocialProvider.apple
              ? OAuthProvider.apple
              : OAuthProvider.google,
          redirectTo: kIsWeb ? Uri.base.removeFragment().toString() : mobileRedirect,
        ),
      );

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<void> deleteAccount() async {
    await _client.rpc<void>('delete_my_account');
    try {
      await _client.auth.signOut(scope: SignOutScope.local);
    } on AuthException {
      // The user no longer exists on the server; the local session is
      // cleared either way.
    }
  }

  @override
  Future<UserProfile?> fetchMyProfile() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    final row = await _client
        .from('profiles')
        .select('id, role, full_name, phone, avatar_path, locale')
        .eq('id', uid)
        .maybeSingle();
    return row == null ? null : UserProfile.fromJson(row);
  }

  @override
  Future<void> updateMyProfile({String? fullName, String? phone}) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return;
    await _client.from('profiles').update({
      if (fullName != null) 'full_name': fullName.trim(),
      if (phone != null) 'phone': phone.trim().isEmpty ? null : phone.trim(),
    }).eq('id', uid);
  }

  @override
  Future<void> becomePhotographer(String displayName) => _client.rpc<void>(
        'become_photographer',
        params: {'p_display_name': displayName.trim()},
      );

  static void _checkEmail(String email) {
    if (!isValidEmail(email)) {
      throw const AuthFailure(AuthFailureKind.invalidEmail);
    }
  }

  static AuthFailureKind _kindFor(AuthException e, {AuthFailureKind? fallback}) {
    final code = e.code ?? '';
    final message = e.message.toLowerCase();
    if (e.statusCode == '429' || code.startsWith('over_')) {
      return AuthFailureKind.tooManyRequests;
    }
    switch (code) {
      case 'invalid_credentials':
        return AuthFailureKind.invalidCredentials;
      case 'email_not_confirmed':
        return AuthFailureKind.emailNotConfirmed;
      case 'user_already_exists':
      case 'email_exists':
        return AuthFailureKind.emailInUse;
      case 'weak_password':
        return AuthFailureKind.weakPassword;
      case 'email_address_invalid':
        return AuthFailureKind.invalidEmail;
      case 'otp_expired':
        return AuthFailureKind.invalidCode;
      case 'provider_disabled':
      case 'validation_failed':
        if (message.contains('provider')) {
          return AuthFailureKind.providerNotReady;
        }
    }
    if (message.contains('provider') && message.contains('not enabled')) {
      return AuthFailureKind.providerNotReady;
    }
    return fallback ?? AuthFailureKind.unknown;
  }
}
