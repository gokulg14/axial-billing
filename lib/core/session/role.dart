/// Application user roles.
enum Role {
  owner,
  admin,
  user;

  /// Parses a role name stored in the database or `--dart-define`.
  static Role fromName(String value) {
    final String normalized = value.trim().toLowerCase();
    for (final Role role in Role.values) {
      if (role.name == normalized) {
        return role;
      }
    }
    return Role.user;
  }
}
