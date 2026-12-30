import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_info.dart';
import '../../core/l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../services/company_service.dart';
import '../../services/settings_service.dart';

/// Displays application branding, version, database schema version, data path, and support contact (`/about`).
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppBranding branding = ref.watch(appBrandingProvider);
    final int schemaVersion = ref.watch(appDatabaseProvider).schemaVersion;
    final Map<String, String> settings =
        ref.watch(allSettingsProvider).value ?? const <String, String>{};
    final String supportName = (settings['support_name'] ?? '').trim();
    final String supportPhone = (settings['support_phone'] ?? '').trim();
    final String? logoPath = branding.appLogoPath;
    final bool hasLogo =
        logoPath != null && logoPath.isNotEmpty && File(logoPath).existsSync();

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      if (hasLogo) ...<Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.file(
                            File(logoPath),
                            width: 40,
                            height: 40,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Text(
                        branding.appName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _InfoRow(label: l10n.aboutVersionLabel, value: kAppVersion),
                  _InfoRow(
                    label: l10n.aboutSchemaVersionLabel,
                    value: '$schemaVersion',
                  ),
                  FutureBuilder<Directory>(
                    future: ref.read(axialDataDirProvider)(),
                    builder: (BuildContext _, AsyncSnapshot<Directory> snap) =>
                        _InfoRow(
                          label: l10n.aboutDataFolderLabel,
                          value: snap.data?.path ?? '-',
                        ),
                  ),
                  const Divider(height: 28),
                  Text(
                    l10n.aboutSupportTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    label: l10n.aboutSupportName,
                    value: supportName.isEmpty
                        ? l10n.aboutSupportEmpty
                        : supportName,
                  ),
                  _InfoRow(
                    label: l10n.aboutSupportPhone,
                    value: supportPhone.isEmpty
                        ? l10n.aboutSupportEmpty
                        : supportPhone,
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 210,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
