import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vizo_core/vizo_core.dart';

/// Why an auth action failed, in terms the UI can explain.
enum AuthFailureKind { invalidEmail, invalidCode, tooManyRequests, unknown }

class AuthFailure implements Exception {
  const AuthFailure(this.kind);

  final AuthFailureKind kind;

  @override
  String toString() => 'AuthFailure($kind)';
}

/// Sign-in with a one-time code sent by email.
abstract interface class AuthRepository {
  /// Emits the current user immediately, then every change.
  Stream<AppUser?> authStateChanges();

  Future<void> sendEmailCode(String email);
  Future<void> verifyEmailCode({required String email, required String code});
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

// -----------------------------------------------------------------------------
// Supabase
// -----------------------------------------------------------------------------

class SupabaseAuthRepository implements AuthRepository, ProfileRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  AppUser? _toAppUser(User? user) =>
      user == null ? null : AppUser(id: user.id, email: user.email);

  @override
  Stream<AppUser?> authStateChanges() =>
      _client.auth.onAuthStateChange.map((s) => _toAppUser(s.session?.user));

  @override
  Future<void> sendEmailCode(String email) async {
    if (!isValidEmail(email)) {
      throw const AuthFailure(AuthFailureKind.invalidEmail);
    }
    try {
      await _client.auth.signInWithOtp(email: normalizeEmail(email));
    } on AuthException catch (e) {
      throw AuthFailure(_kindFor(e));
    }
  }

  @override
  Future<void> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    try {
      await _client.auth.verifyOTP(
        email: normalizeEmail(email),
        token: code.trim(),
        type: OtpType.email,
      );
    } on AuthException catch (e) {
      final kind = _kindFor(e);
      throw AuthFailure(
        kind == AuthFailureKind.unknown ? AuthFailureKind.invalidCode : kind,
      );
    }
  }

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

  static AuthFailureKind _kindFor(AuthException e) {
    if (e.statusCode == '429') return AuthFailureKind.tooManyRequests;
    final message = e.message.toLowerCase();
    if (message.contains('expired') || message.contains('invalid')) {
      return AuthFailureKind.invalidCode;
    }
    return AuthFailureKind.unknown;
  }
}
