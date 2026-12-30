import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../data/database.dart';

/// Amber banner reminding the user that prototype backups are unencrypted.
class BackupSecurityBanner extends StatelessWidget {
  const BackupSecurityBanner({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.shield_outlined, color: AppColors.warning, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

/// Summary card showing latest successful backup timestamp and path, or warning text.
class LastBackupCard extends StatelessWidget {
  const LastBackupCard({required this.historyAsync, super.key});

  final AsyncValue<List<BackupLogRow>> historyAsync;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final BackupLogRow? latestOk = historyAsync.value
        ?.where((BackupLogRow r) => r.status == 'ok')
        .firstOrNull;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.backupLastBackupLabel,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            if (latestOk == null)
              Text(
                l10n.backupNoBackupYet,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w600,
                ),
              )
            else ...<Widget>[
              Text(
                displayTimestamp(latestOk.createdAt),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              SelectableText(
                latestOk.path,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Card with backup folder selector, detected drive chips, Back up now, and Restore buttons.
class BackupActionsCard extends StatelessWidget {
  const BackupActionsCard({
    required this.selectedFolder,
    required this.drives,
    required this.busy,
    required this.onSelectDrive,
    required this.onChooseFolder,
    required this.onBackupNow,
    required this.onRestore,
    super.key,
  });

  final String selectedFolder;
  final List<String> drives;
  final bool busy;
  final ValueChanged<String> onSelectDrive;
  final VoidCallback onChooseFolder;
  final VoidCallback onBackupNow;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.backupFolderLabel,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        selectedFolder.isEmpty ? '-' : selectedFolder,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: busy ? null : onChooseFolder,
                  icon: const Icon(Icons.folder_open, size: 18),
                  label: Text(l10n.backupChooseFolder),
                ),
              ],
            ),
            if (drives.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                l10n.backupUsbDrivesLabel,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final String drive in drives)
                    ActionChip(
                      avatar: const Icon(Icons.usb, size: 16),
                      label: Text(drive),
                      onPressed: busy ? null : () => onSelectDrive(drive),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: busy ? null : onBackupNow,
                  icon: const Icon(Icons.backup, size: 18),
                  label: Text(l10n.backupNowButton),
                ),
                OutlinedButton.icon(
                  onPressed: busy ? null : onRestore,
                  icon: const Icon(Icons.restore_page_outlined, size: 18),
                  label: Text(l10n.backupRestoreButton),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Recent backup operations table (`Time`, `Type`, `Status`, `Path`).
class BackupHistoryTable extends StatelessWidget {
  const BackupHistoryTable({required this.rows, super.key});

  final List<BackupLogRow> rows;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (rows.isEmpty) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l10n.backupNoHistoryYet),
        ),
      );
    }
    return Card(
      margin: EdgeInsets.zero,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: <DataColumn>[
            DataColumn(label: Text(l10n.backupColTime)),
            DataColumn(label: Text(l10n.backupColType)),
            DataColumn(label: Text(l10n.backupColStatus)),
            DataColumn(label: Text(l10n.backupColPath)),
          ],
          rows: <DataRow>[
            for (final BackupLogRow r in rows)
              DataRow(
                cells: <DataCell>[
                  DataCell(Text(displayTimestamp(r.createdAt))),
                  DataCell(
                    Text(
                      r.backupType == 'manual'
                          ? l10n.backupTypeManual
                          : l10n.backupTypePreRestore,
                    ),
                  ),
                  DataCell(
                    Text(
                      r.status == 'ok'
                          ? l10n.backupStatusOk
                          : l10n.backupStatusFailed,
                      style: TextStyle(
                        color: r.status == 'ok'
                            ? AppColors.success
                            : AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  DataCell(Text(r.path)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
