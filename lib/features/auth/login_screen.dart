import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/logging/app_logger.dart';
import '../../core/session/session_provider.dart';
import '../../services/company_service.dart';

/// Username/password login screen with password visibility toggle and language switch.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _usernameFocus = FocusNode();

  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _usernameFocus.dispose();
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
      await ref
          .read(sessionProvider.notifier)
          .login(_usernameController.text, _passwordController.text);
    } on AppException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _errorText = localizedMessage(l10n, e));
    } catch (e, st) {
      AppLogger.error('auth', 'Unexpected error during login', e, st);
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
    final Locale locale = ref.watch(localeProvider);
    final AppBranding branding = ref.watch(appBrandingProvider);
    final String? logoPath = branding.appLogoPath;
    final bool hasLogo =
        logoPath != null && logoPath.isNotEmpty && File(logoPath).existsSync();

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: <Widget>[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Tooltip(
                            message: branding.appName,
                            child: hasLogo
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: Image.file(
                                      File(logoPath),
                                      width: 32,
                                      height: 32,
                                      fit: BoxFit.contain,
                                    ),
                                  )
                                : Icon(
                                    Icons.receipt_long,
                                    size: 32,
                                    color: colors.primary,
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Text(branding.appName, style: textTheme.titleLarge),
                        ],
                      ),
                      SegmentedButton<String>(
                        segments: <ButtonSegment<String>>[
                          ButtonSegment<String>(
                            value: 'en',
                            label: Text(l10n.english),
                          ),
                          ButtonSegment<String>(
                            value: 'ml',
                            label: Text(l10n.malayalam),
                          ),
                        ],
                        selected: <String>{locale.languageCode},
                        onSelectionChanged: (Set<String> selected) {
                          if (selected.isNotEmpty) {
                            ref
                                .read(localeProvider.notifier)
                                .setLocale(Locale(selected.first));
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.loginSubtitle, style: textTheme.bodyMedium),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _usernameController,
                    focusNode: _usernameFocus,
                    autofocus: true,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: l10n.username),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: l10n.password,
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword
                            ? l10n.showPassword
                            : l10n.hidePassword,
                        onPressed: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                        icon: Icon(
                          _obscurePassword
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
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.login),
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
