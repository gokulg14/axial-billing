import 'role.dart';

/// Authenticated application user domain model.
class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    required this.mustChangePassword,
    this.isActive = true,
    this.lastLogin,
  });

  final int id;
  final String username;
  final String fullName;
  final Role role;
  final bool mustChangePassword;
  final bool isActive;
  final String? lastLogin;

  AppUser copyWith({
    int? id,
    String? username,
    String? fullName,
    Role? role,
    bool? mustChangePassword,
    bool? isActive,
    String? lastLogin,
  }) {
    return AppUser(
      id: id ?? this.id,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
      isActive: isActive ?? this.isActive,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }
}
