import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/logging/app_logger.dart';
import '../../core/session/app_user.dart';
import '../../core/session/role.dart';
import '../../core/session/session_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../services/user_service.dart';
import 'providers/users_provider.dart';
import 'widgets/add_user_dialog.dart';
import 'widgets/reset_password_dialog.dart';

/// User management screen for Admin and Owner roles.
class UsersScreen extends ConsumerWidget {
  const UsersScreen({super.key});

  Future<void> _onAddUser(
    BuildContext context,
    WidgetRef ref,
    Role actorRole,
  ) async {
    final bool created = await showAddUserDialog(
      context,
      ref,
      actorRole: actorRole,
    );
    if (!created || !context.mounted) {
      return;
    }
    ref.invalidate(usersListProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(l10n.userCreated)));
  }

  Future<void> _onResetPassword(
    BuildContext context,
    WidgetRef ref,
    AppUser target,
  ) async {
    final bool reset = await showResetPasswordDialog(context, ref, target);
    if (!reset || !context.mounted) {
      return;
    }
    ref.invalidate(usersListProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(l10n.passwordResetDone)));
  }

  Future<void> _onToggleActive(
    BuildContext context,
    WidgetRef ref,
    AppUser target,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool nextActive = !target.isActive;
    try {
      await ref.read(userServiceProvider).setActive(target.id, nextActive);
      if (!context.mounted) {
        return;
      }
      ref.invalidate(usersListProvider);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(nextActive ? l10n.userEnabled : l10n.userDisabled),
          ),
        );
    } on AppException catch (e) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(localizedMessage(l10n, e))));
    } catch (e, st) {
      AppLogger.error('users', 'Unexpected error toggling user status', e, st);
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l10n.errUnexpected)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Role actorRole = ref.watch(sessionProvider)?.role ?? Role.user;
    final AsyncValue<List<AppUser>> usersAsync = ref.watch(usersListProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(l10n.users, style: textTheme.titleLarge),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _onAddUser(context, ref, actorRole),
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: Text(l10n.addUser),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: usersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (Object error, StackTrace _) {
                final String message = error is AppException
                    ? localizedMessage(l10n, error)
                    : l10n.errUnexpected;
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(message),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => ref.invalidate(usersListProvider),
                        child: Text(l10n.confirm),
                      ),
                    ],
                  ),
                );
              },
              data: (List<AppUser> users) {
                if (users.isEmpty) {
                  return Center(child: Text(l10n.noUsersFound));
                }
                return SingleChildScrollView(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columnSpacing: 20,
                      horizontalMargin: 12,
                      dataTextStyle: textTheme.bodySmall,
                      columns: <DataColumn>[
                        DataColumn(label: Text(l10n.name)),
                        DataColumn(label: Text(l10n.username)),
                        DataColumn(label: Text(l10n.role)),
                        DataColumn(label: Text(l10n.status)),
                        DataColumn(label: Text(l10n.lastLogin)),
                        DataColumn(label: Text(l10n.actions)),
                      ],
                      rows: users.map((AppUser user) {
                        return DataRow(
                          cells: <DataCell>[
                            DataCell(Text(user.fullName)),
                            DataCell(Text(user.username)),
                            DataCell(Text(_roleLabel(l10n, user.role))),
                            DataCell(
                              Text(
                                user.isActive ? l10n.active : l10n.inactive,
                                style: TextStyle(
                                  color: user.isActive
                                      ? AppColors.success
                                      : AppColors.error,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(_formatLastLogin(l10n, user.lastLogin)),
                            ),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  OutlinedButton(
                                    onPressed: () =>
                                        _onResetPassword(context, ref, user),
                                    child: Text(l10n.resetPassword),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: () =>
                                        _onToggleActive(context, ref, user),
                                    child: Text(
                                      user.isActive
                                          ? l10n.disableUser
                                          : l10n.enableUser,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static String _roleLabel(AppLocalizations l10n, Role role) {
    switch (role) {
      case Role.owner:
        return l10n.roleOwner;
      case Role.admin:
        return l10n.roleAdmin;
      case Role.user:
        return l10n.roleUser;
    }
  }

  static String _formatLastLogin(AppLocalizations l10n, String? isoTimestamp) {
    if (isoTimestamp == null || isoTimestamp.isEmpty) {
      return l10n.never;
    }
    final List<String> parts = isoTimestamp.split('T');
    if (parts.length != 2 || parts[1].length < 5) {
      return isoTimestamp;
    }
    try {
      return '${displayDate(parts[0])} ${parts[1].substring(0, 5)}';
    } on AppException {
      return isoTimestamp;
    }
  }
}
