import 'user_role.dart';

/// The signed-in person, as known to authentication.
class AppUser {
  const AppUser({required this.id, this.email});

  final String id;
  final String? email;

  @override
  bool operator ==(Object other) =>
      other is AppUser && other.id == id && other.email == email;

  @override
  int get hashCode => Object.hash(id, email);
}

/// A row of `public.profiles`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.role,
    this.fullName,
    this.phone,
    this.avatarPath,
    this.locale = 'ar',
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      role: UserRole.fromName(json['role'] as String?),
      fullName: json['full_name'] as String?,
      phone: json['phone'] as String?,
      avatarPath: json['avatar_path'] as String?,
      locale: json['locale'] as String? ?? 'ar',
    );
  }

  final String id;
  final UserRole role;
  final String? fullName;
  final String? phone;
  final String? avatarPath;
  final String locale;

  /// New accounts finish sign-up by giving a name and choosing a role.
  bool get needsOnboarding => (fullName ?? '').trim().isEmpty;

  bool get isPhotographer => role == UserRole.photographer;

  UserProfile copyWith({
    UserRole? role,
    String? fullName,
    String? phone,
    String? avatarPath,
    String? locale,
  }) {
    return UserProfile(
      id: id,
      role: role ?? this.role,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      avatarPath: avatarPath ?? this.avatarPath,
      locale: locale ?? this.locale,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is UserProfile &&
      other.id == id &&
      other.role == role &&
      other.fullName == fullName &&
      other.phone == phone &&
      other.avatarPath == avatarPath &&
      other.locale == locale;

  @override
  int get hashCode =>
      Object.hash(id, role, fullName, phone, avatarPath, locale);
}
