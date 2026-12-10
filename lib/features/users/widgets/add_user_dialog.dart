import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/session/role.dart';
import '../../../services/user_service.dart';

/// Opens the dialog to create a user; returns `true` when created.
Future<bool> showAddUserDialog(
  BuildContext context,
  WidgetRef ref, {
  required Role actorRole,
}) async {
  final bool? created = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) =>
        _AddUserDialog(actorRole: actorRole, ref: ref),
  );
  return created ?? false;
}

class _AddUserDialog extends StatefulWidget {
  const _AddUserDialog({required this.actorRole, required this.ref});

  final Role actorRole;
  final WidgetRef ref;

  @override
  State<_AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends State<_AddUserDialog> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  Role _selectedRole = Role.user;
  bool _obscure = true;
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      await widget.ref
          .read(userServiceProvider)
          .createUser(
            _usernameController.text,
            _fullNameController.text,
            _passwordController.text,
            _selectedRole,
          );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on AppException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _errorText = localizedMessage(l10n, e));
    } catch (e, st) {
      AppLogger.error('users', 'Unexpected error creating user', e, st);
      if (!mounted) {
        return;
      }
      setState(() => _errorText = l10n.errUnexpected);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final List<Role> allowedRoles = widget.actorRole == Role.owner
        ? <Role>[Role.user, Role.admin]
        : <Role>[Role.user];

    return AlertDialog(
      title: Text(l10n.addUser),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: _fullNameController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.fullName),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _usernameController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.username),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<Role>(
                initialValue: _selectedRole,
                decoration: InputDecoration(labelText: l10n.role),
                items: allowedRoles
                    .map(
                      (Role r) => DropdownMenuItem<Role>(
                        value: r,
                        child: Text(
                          r == Role.admin ? l10n.roleAdmin : l10n.roleUser,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _submitting
                    ? null
                    : (Role? value) {
                        if (value != null) {
                          setState(() => _selectedRole = value);
                        }
                      },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: l10n.password,
                  suffixIcon: IconButton(
                    tooltip: _obscure ? l10n.showPassword : l10n.hidePassword,
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              if (_errorText != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(_errorText!, style: TextStyle(color: colors.error)),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _submitting
              ? null
              : () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
