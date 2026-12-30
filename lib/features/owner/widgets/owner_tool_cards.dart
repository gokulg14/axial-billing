import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_info.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../data/providers.dart';

/// Maintenance card on Owner Tools: Rebuild stock totals & Open logs folder.
class OwnerMaintenanceCard extends StatelessWidget {
  const OwnerMaintenanceCard({
    required this.busy,
    required this.onRebuildStock,
    required this.onOpenLogs,
    super.key,
  });

  final bool busy;
  final VoidCallback onRebuildStock;
  final VoidCallback onOpenLogs;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.ownerMaintenanceTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: busy ? null : onRebuildStock,
                  icon: const Icon(Icons.sync, size: 18),
                  label: Text(l10n.ownerRebuildStockBtn),
                ),
                OutlinedButton.icon(
                  onPressed: busy ? null : onOpenLogs,
                  icon: const Icon(Icons.folder_open, size: 18),
                  label: Text(l10n.ownerOpenLogsBtn),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Diagnostics folder export card on Owner Tools.
class OwnerDiagnosticsCard extends StatelessWidget {
  const OwnerDiagnosticsCard({
    required this.busy,
    required this.onExportDiagnostics,
    super.key,
  });

  final bool busy;
  final VoidCallback onExportDiagnostics;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.ownerDiagnosticsTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(l10n.ownerDiagnosticsDesc),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: busy ? null : onExportDiagnostics,
              icon: const Icon(Icons.medical_services_outlined, size: 18),
              label: Text(l10n.ownerExportDiagnosticsBtn),
            ),
          ],
        ),
      ),
    );
  }
}

/// Demo data loader and removal card on Owner Tools.
class OwnerDemoDataCard extends StatelessWidget {
  const OwnerDemoDataCard({
    required this.busy,
    required this.canRemoveDemo,
    required this.onLoadDemo,
    required this.onRemoveDemo,
    super.key,
  });

  final bool busy;
  final bool canRemoveDemo;
  final VoidCallback onLoadDemo;
  final VoidCallback onRemoveDemo;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.ownerDemoTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(l10n.ownerDemoDesc),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: busy ? null : onLoadDemo,
                  icon: const Icon(Icons.dataset_outlined, size: 18),
                  label: Text(l10n.ownerLoadDemoBtn),
                ),
                OutlinedButton.icon(
                  onPressed: (!busy && canRemoveDemo) ? onRemoveDemo : null,
                  icon: const Icon(Icons.restore, size: 18),
                  label: Text(l10n.ownerRemoveDemoBtn),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Version, schema, and data path summary card on Owner Tools.
class OwnerVersionCard extends ConsumerWidget {
  const OwnerVersionCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int schemaVersion = ref.watch(appDatabaseProvider).schemaVersion;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.ownerVersionTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text('${l10n.aboutVersionLabel}: $kAppVersion'),
            const SizedBox(height: 4),
            Text('${l10n.aboutSchemaVersionLabel}: $schemaVersion'),
            const SizedBox(height: 4),
            FutureBuilder<Directory>(
              future: ref.read(axialDataDirProvider)(),
              builder: (BuildContext _, AsyncSnapshot<Directory> snap) => Text(
                '${l10n.aboutDataFolderLabel}: ${snap.data?.path ?? '-'}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
