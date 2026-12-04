import 'dart:async';

import 'package:vizo_core/vizo_core.dart';

import '../../photographer/data/photographer_repository.dart';
import 'auth_repository.dart';

/// In-memory stand-in for Supabase, used when the app runs without backend
/// settings (the web preview and widget tests). Any email works and the code
/// is always [demoCode]. Data lives only while the app is open.
class DemoBackend
    implements AuthRepository, ProfileRepository, PhotographerRepository {
  static const demoCode = '123456';

  final _changes = StreamController<AppUser?>.broadcast();
  final _idsByEmail = <String, String>{};
  final _profiles = <String, UserProfile>{};

  // Photographer data, by user id.
  final _photographers = <String, PhotographerProfile>{};
  final _categories = <String, Set<int>>{};
  final _areas = <String, List<ServiceArea>>{};
  final _packages = <String, List<PhotoPackage>>{};
  var _nextPackageId = 1;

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
    _photographers.remove(user.id);
    _categories.remove(user.id);
    _areas.remove(user.id);
    _packages.remove(user.id);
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
    _photographers.putIfAbsent(
      user.id,
      () => PhotographerProfile(id: user.id, displayName: displayName.trim()),
    );
  }

  String get _uid {
    final user = _current;
    if (user == null) throw StateError('Not signed in');
    return user.id;
  }

  @override
  Future<PhotographerProfile?> fetchMine() async => _photographers[_uid];

  @override
  Future<void> updateMine(PhotographerProfile profile) async {
    _photographers[_uid] = profile;
  }

  @override
  Future<Set<int>> fetchMyCategoryIds() async => {...?_categories[_uid]};

  @override
  Future<void> setMyCategories(Set<int> categoryIds) async {
    _categories[_uid] = {...categoryIds};
  }

  @override
  Future<List<ServiceArea>> fetchMyServiceAreas() async =>
      [...?_areas[_uid]];

  @override
  Future<void> setMyServiceAreas(List<ServiceArea> areas) async {
    _areas[_uid] = [...areas];
  }

  @override
  Future<List<PhotoPackage>> fetchMyPackages() async => [...?_packages[_uid]];

  @override
  Future<void> savePackage(PhotoPackage package) async {
    final list = _packages.putIfAbsent(_uid, () => []);
    final id = package.id;
    if (id == null) {
      list.add(package.withId('demo-package-${_nextPackageId++}'));
    } else {
      final index = list.indexWhere((p) => p.id == id);
      if (index >= 0) list[index] = package;
    }
  }

  @override
  Future<void> deletePackage(String id) async {
    _packages[_uid]?.removeWhere((p) => p.id == id);
  }
}
