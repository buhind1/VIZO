import 'dart:async';

import 'package:vizo_core/vizo_core.dart';

import 'auth_repository.dart';

/// In-memory stand-in for Supabase, used when the app runs without backend
/// settings (the web preview and widget tests). Any email works and the code
/// is always [demoCode]. Data lives only while the app is open.
class DemoBackend implements AuthRepository, ProfileRepository {
  static const demoCode = '123456';

  final _changes = StreamController<AppUser?>.broadcast();
  final _idsByEmail = <String, String>{};
  final _profiles = <String, UserProfile>{};

  /// Display names of photographer profiles, by user id.
  final photographerNames = <String, String>{};

  AppUser? _current;
  String? _pendingEmail;

  AppUser? get currentUser => _current;

  void _emit(AppUser? user) {
    _current = user;
    _changes.add(user);
  }

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield _current;
    yield* _changes.stream;
  }

  @override
  Future<void> sendEmailCode(String email) async {
    if (!isValidEmail(email)) {
      throw const AuthFailure(AuthFailureKind.invalidEmail);
    }
    _pendingEmail = normalizeEmail(email);
  }

  @override
  Future<void> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    final normalized = normalizeEmail(email);
    if (code.trim() != demoCode || normalized != _pendingEmail) {
      throw const AuthFailure(AuthFailureKind.invalidCode);
    }
    final id = _idsByEmail.putIfAbsent(
      normalized,
      () => 'demo-user-${_idsByEmail.length + 1}',
    );
    _profiles.putIfAbsent(id, () => UserProfile(id: id, role: UserRole.client));
    _pendingEmail = null;
    _emit(AppUser(id: id, email: normalized));
  }

  @override
  Future<void> signOut() async => _emit(null);

  @override
  Future<void> deleteAccount() async {
    final user = _current;
    if (user == null) return;
    _profiles.remove(user.id);
    photographerNames.remove(user.id);
    _idsByEmail.removeWhere((_, id) => id == user.id);
    _emit(null);
  }

  @override
  Future<UserProfile?> fetchMyProfile() async {
    final user = _current;
    return user == null ? null : _profiles[user.id];
  }

  @override
  Future<void> updateMyProfile({String? fullName, String? phone}) async {
    final user = _current;
    if (user == null) return;
    final profile = _profiles[user.id]!;
    _profiles[user.id] = profile.copyWith(
      fullName: fullName?.trim(),
      phone: phone?.trim(),
    );
  }

  @override
  Future<void> becomePhotographer(String displayName) async {
    final user = _current;
    if (user == null) return;
    final profile = _profiles[user.id]!;
    if (profile.role == UserRole.client) {
      _profiles[user.id] = profile.copyWith(role: UserRole.photographer);
    }
    photographerNames.putIfAbsent(user.id, () => displayName.trim());
  }
}
