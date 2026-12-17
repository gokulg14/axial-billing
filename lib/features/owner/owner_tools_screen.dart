import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/logging/app_logger.dart';
import '../../data/database.dart';
import '../../services/company_service.dart';
import '../settings/widgets/logo_picker_field.dart';

/// Owner-only tools screen showing application Branding configuration.
class OwnerToolsScreen extends ConsumerStatefulWidget {
  const OwnerToolsScreen({super.key});

  @override
  ConsumerState<OwnerToolsScreen> createState() => _OwnerToolsScreenState();
}

class _OwnerToolsScreenState extends ConsumerState<OwnerToolsScreen> {
  final TextEditingController _appNameController = TextEditingController();

  String? _appLogoPath;
  bool _initialized = false;
  bool _saving = false;
  String? _errorText;

  @override
  void dispose() {
    _appNameController.dispose();
    super.dispose();
  }

  void _sync(CompanyRow? company) {
    if (_initialized) {
      return;
    }
    _initialized = true;
    final String existingName = company?.appName.trim() ?? '';
    _appNameController.text = existingName.isEmpty ? 'AXIAL' : existingName;
    _appLogoPath = company?.appLogoPath;
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      await ref
          .read(companyServiceProvider)
          .saveBranding(_appNameController.text, _appLogoPath);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l10n.infoSaved)));
    } on AppException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _errorText = localizedMessage(l10n, e));
    } catch (e, st) {
      AppLogger.error('owner', 'Failed saving branding settings', e, st);
      if (!mounted) {
        return;
      }
      setState(() => _errorText = l10n.errUnexpected);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AsyncValue<CompanyRow?> companyAsync = ref.watch(
      companyStreamProvider,
    );

    return Scaffold(
      body: companyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) =>
            Center(child: Text(l10n.errUnexpected)),
        data: (CompanyRow? company) {
          _sync(company);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.ownerTools, style: textTheme.titleLarge),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(l10n.brandingTitle, style: textTheme.titleLarge),
                          const SizedBox(height: 6),
                          Text(
                            l10n.brandingNote,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 20),
                          TextField(
                            controller: _appNameController,
                            decoration: InputDecoration(
                              labelText: l10n.brandingAppName,
                            ),
                          ),
                          const SizedBox(height: 16),
                          LogoPickerField(
                            label: l10n.brandingAppLogo,
                            kind: 'app',
                            logoPath: _appLogoPath,
                            onChanged: (String? path) =>
                                setState(() => _appLogoPath = path),
                          ),
                          if (_errorText != null) ...<Widget>[
                            const SizedBox(height: 16),
                            Text(
                              _errorText!,
                              style: TextStyle(color: colors.error),
                            ),
                          ],
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: _saving ? null : _save,
                            child: Text(l10n.save),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
