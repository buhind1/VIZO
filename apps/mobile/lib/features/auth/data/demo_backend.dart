import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:vizo_core/vizo_core.dart';

import '../../availability/data/availability_repository.dart';
import '../../photographer/data/photographer_repository.dart';
import '../../portfolio/data/portfolio_repository.dart';
import 'auth_repository.dart';

/// In-memory stand-in for Supabase, used when the app runs without backend
/// settings (the web preview and widget tests). Any email works and the code
/// is always [demoCode]. Data lives only while the app is open.
class DemoBackend
    implements
        AuthRepository,
        ProfileRepository,
        PhotographerRepository,
        PortfolioRepository,
        AvailabilityRepository {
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
  final _portfolio = <String, List<PortfolioItem>>{};
  final _imageBytes = <String, PickedImage>{};
  final _closedDays = <String, Set<DateTime>>{};

  AppUser? _current;

  /// Passwords and confirmation state, by email.
  final _passwords = <String, String>{};
  final _confirmed = <String>{};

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

  void _signInAs(String email, {String? fullName}) {
    final id = _idsByEmail.putIfAbsent(
      email,
      () => 'demo-user-${_idsByEmail.length + 1}',
    );
    _profiles.putIfAbsent(
      id,
      () => UserProfile(id: id, role: UserRole.client, fullName: fullName),
    );
    _emit(AppUser(id: id, email: email));
  }

  @override
  Future<bool> signUp({required String email, required String password}) async {
    if (!isValidEmail(email)) {
      throw const AuthFailure(AuthFailureKind.invalidEmail);
    }
    if (!isValidPassword(password)) {
      throw const AuthFailure(AuthFailureKind.weakPassword);
    }
    final key = normalizeEmail(email);
    if (_confirmed.contains(key)) {
      throw const AuthFailure(AuthFailureKind.emailInUse);
    }
    _passwords[key] = password;
    return true;
  }

  @override
  Future<void> confirmSignUp({
    required String email,
    required String code,
  }) async {
    final key = normalizeEmail(email);
    if (code.trim() != demoCode || !_passwords.containsKey(key)) {
      throw const AuthFailure(AuthFailureKind.invalidCode);
    }
    _confirmed.add(key);
    _signInAs(key);
  }

  @override
  Future<void> resendSignUpCode(String email) async {}

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (!isValidEmail(email)) {
      throw const AuthFailure(AuthFailureKind.invalidEmail);
    }
    final key = normalizeEmail(email);
    if (_passwords[key] != password) {
      throw const AuthFailure(AuthFailureKind.invalidCredentials);
    }
    if (!_confirmed.contains(key)) {
      throw const AuthFailure(AuthFailureKind.emailNotConfirmed);
    }
    _signInAs(key);
  }

  @override
  Future<void> sendPasswordResetCode(String email) async {
    if (!isValidEmail(email)) {
      throw const AuthFailure(AuthFailureKind.invalidEmail);
    }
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
    final key = normalizeEmail(email);
    if (code.trim() != demoCode || !_confirmed.contains(key)) {
      throw const AuthFailure(AuthFailureKind.invalidCode);
    }
    _passwords[key] = newPassword;
    _signInAs(key);
  }

  /// In the demo, Apple/Google sign in as a sample account at once.
  @override
  Future<void> signInWith(SocialProvider provider) async {
    final email = '${provider.name}.user@demo.vizo';
    _confirmed.add(email);
    _signInAs(email, fullName: provider == SocialProvider.apple ? 'Apple User' : 'Google User');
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
    _portfolio.remove(user.id);
    _closedDays.remove(user.id);
    final email = user.email;
    if (email != null) {
      _passwords.remove(email);
      _confirmed.remove(email);
    }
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

  @override
  Future<List<PortfolioItem>> fetchMyPortfolio() async =>
      [...?_portfolio[_uid]];

  @override
  Future<void> addToMyPortfolio(PickedImage image) async {
    final uid = _uid;
    final path = '$uid/${newImageName(image.extension)}';
    _imageBytes[path] = image;
    _portfolio.putIfAbsent(uid, () => []).insert(
          0,
          PortfolioItem(id: path, storagePath: path),
        );
  }

  @override
  Future<void> deleteFromMyPortfolio(PortfolioItem item) async {
    _portfolio[_uid]?.removeWhere((i) => i.id == item.id);
    _imageBytes.remove(item.storagePath);
  }

  @override
  ImageProvider imageFor(PortfolioItem item) {
    final image = _imageBytes[item.storagePath];
    return MemoryImage(image?.bytes ?? kTransparentPixel);
  }

  @override
  Future<PublicPhotographer?> fetchPublicPhotographer(String id) async {
    final profile = _photographers[id];
    if (profile == null) return null;
    return PublicPhotographer(
      profile: profile,
      categoryIds: {...?_categories[id]},
      serviceAreas: [...?_areas[id]],
      packages: [...?_packages[id]?.where((p) => p.isActive)],
      portfolio: [...?_portfolio[id]],
    );
  }

  /// Sample bookings so the calendar can be tried without a backend:
  /// a repeating weekly pattern of busy days after today.
  static int sampleBooked(DateTime day, int capacity) {
    switch (day.day % 7) {
      case 3:
        return 1.clamp(0, capacity);
      case 5:
        return capacity;
      case 6:
        return (capacity - 1).clamp(0, capacity);
      default:
        return 0;
    }
  }

  @override
  Future<List<DayAvailability>> fetchAvailability(
    String photographerId,
    DateTime from,
    DateTime to,
  ) async {
    final profile = _photographers[photographerId];
    if (profile == null) return const [];
    final isOwner = _current?.id == photographerId;
    final today = dateOnly(DateTime.now());
    final closed = _closedDays[photographerId] ?? const <DateTime>{};
    final cap = profile.teamSize;
    final out = <DayAvailability>[];
    for (var d = dateOnly(from);
        !d.isAfter(to) && out.length < 63;
        d = DateTime(d.year, d.month, d.day + 1)) {
      final isClosed = closed.contains(d);
      final booked = d.isAfter(today) ? sampleBooked(d, cap) : 0;
      final beyond = d.isAfter(
        today.add(Duration(days: profile.maxAdvanceDays)),
      );
      final isHoliday = profile.isHoliday(d);
      out.add(DayAvailability(
        day: d,
        capacity: cap,
        available:
            !isOwner && (isClosed || isHoliday || beyond) ? 0 : cap - booked,
        closed: isOwner && isClosed,
        holiday: isOwner && isHoliday,
      ));
    }
    return out;
  }

  @override
  Future<void> setDayClosed(DateTime day, {required bool closed}) async {
    final days = _closedDays.putIfAbsent(_uid, () => <DateTime>{});
    if (closed) {
      days.add(dateOnly(day));
    } else {
      days.remove(dateOnly(day));
    }
  }
}

/// A valid 1×1 transparent PNG.
final kTransparentPixel = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);
