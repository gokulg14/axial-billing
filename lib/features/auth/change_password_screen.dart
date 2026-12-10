import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/logging/app_logger.dart';
import '../../core/session/session_provider.dart';

/// Screen for updating the signed-in user's password (required on forced reset).
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final TextEditingController _oldController = TextEditingController();
  final TextEditingController _newController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool _obscure = true;
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _oldController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (_newController.text != _confirmController.text) {
      setState(() => _errorText = l10n.errPasswordMismatch);
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      await ref
          .read(sessionProvider.notifier)
          .changePassword(_oldController.text, _newController.text);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.infoSaved)));
    } on AppException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _errorText = localizedMessage(l10n, e));
    } catch (e, st) {
      AppLogger.error('auth', 'Unexpected error changing password', e, st);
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
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(l10n.changePasswordTitle, style: textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    l10n.changePasswordRequired,
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _oldController,
                    autofocus: true,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.oldPassword,
                      suffixIcon: IconButton(
                        tooltip: _obscure
                            ? l10n.showPassword
                            : l10n.hidePassword,
                        onPressed: () {
                          setState(() => _obscure = !_obscure);
                        },
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _newController,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: l10n.newPassword),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _confirmController,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: l10n.confirmPassword,
                    ),
                  ),
                  if (_errorText != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(_errorText!, style: TextStyle(color: colors.error)),
                  ],
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      TextButton(
                        onPressed: _submitting
                            ? null
                            : () => ref.read(sessionProvider.notifier).logout(),
                        child: Text(l10n.logout),
                      ),
                      FilledButton(
                        onPressed: _submitting ? null : _submit,
                        child: Text(l10n.updatePassword),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
