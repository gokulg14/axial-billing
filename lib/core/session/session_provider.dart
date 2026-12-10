import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/auth_service.dart';
import 'app_user.dart';
import 'session.dart';

const String _ownerInitialPasswordDefine = String.fromEnvironment(
  'OWNER_INITIAL_PASSWORD',
);

/// Supplies the compile-time initial owner password (empty if unset).
final Provider<String> ownerInitialPasswordProvider = Provider<String>(
  (Ref ref) => _ownerInitialPasswordDefine,
);

/// Holds the active authenticated user and synchronizes [Session.current].
class SessionNotifier extends Notifier<AppUser?> {
  @override
  AppUser? build() {
    ref.onDispose(() {
      Session.current = null;
    });
    return null;
  }

  /// Sets the active user in both Riverpod state and [Session.current].
  void setUser(AppUser? user) {
    Session.current = user;
    state = user;
  }

  /// Signs in with [username] and [password] via [AuthService].
  Future<AppUser> login(String username, String password) async {
    final AppUser user = await ref
        .read(authServiceProvider)
        .login(username, password);
    Session.current = user;
    state = user;
    return user;
  }

  /// Signs out the active user.
  Future<void> logout() async {
    await ref.read(authServiceProvider).logout();
    Session.current = null;
    state = null;
  }

  /// Changes the signed-in user's password and refreshes session state.
  Future<void> changePassword(String oldPassword, String newPassword) async {
    await ref
        .read(authServiceProvider)
        .changePassword(oldPassword, newPassword);
    state = Session.current;
  }
}

/// Provides the current authenticated [AppUser], or `null` when signed out.
final NotifierProvider<SessionNotifier, AppUser?> sessionProvider =
    NotifierProvider<SessionNotifier, AppUser?>(SessionNotifier.new);

/// Bootstraps owner seeding and tracks whether an admin user exists.
class AuthBootstrapNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final AuthService auth = ref.watch(authServiceProvider);
    final String initialOwnerPw = ref.watch(ownerInitialPasswordProvider);
    await auth.ensureOwner(initialOwnerPw);
    return auth.hasAnyAdmin();
  }

  /// Creates the first admin user and updates bootstrap state to `true`.
  Future<AppUser> createFirstAdmin(
    String username,
    String fullName,
    String password,
  ) async {
    final AppUser admin = await ref
        .read(authServiceProvider)
        .createFirstAdmin(username, fullName, password);
    state = const AsyncData<bool>(true);
    return admin;
  }
}

/// Indicates whether at least one admin user exists after startup seeding.
final AsyncNotifierProvider<AuthBootstrapNotifier, bool> authBootstrapProvider =
    AsyncNotifierProvider<AuthBootstrapNotifier, bool>(
      AuthBootstrapNotifier.new,
    );
