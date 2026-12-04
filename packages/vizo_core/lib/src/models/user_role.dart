/// Mirrors the `public.user_role` database enum.
enum UserRole {
  client,
  photographer,
  admin;

  static UserRole fromName(String? value) => UserRole.values.firstWhere(
        (role) => role.name == value,
        orElse: () => UserRole.client,
      );
}
