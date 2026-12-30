import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/dates.dart';
import '../../../data/database.dart';
import '../../../services/audit_log_service.dart';

/// Read-only list of audit entries with click-to-inspect JSON dialog.
class AuditEntriesList extends StatelessWidget {
  const AuditEntriesList({required this.entries, super.key});

  final List<AuditLogEntry> entries;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            color: colors.surfaceContainerHighest,
            child: Row(
              children: <Widget>[
                SizedBox(width: 145, child: Text(l10n.auditColTime)),
                SizedBox(width: 160, child: Text(l10n.auditColUser)),
                Expanded(flex: 2, child: Text(l10n.auditColAction)),
                Expanded(flex: 2, child: Text(l10n.auditColEntity)),
                SizedBox(width: 72, child: Text(l10n.auditColEntityId)),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1),
          Expanded(
            child: ListView.separated(
              itemCount: entries.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, thickness: 1),
              itemBuilder: (BuildContext context, int i) {
                final AuditLogEntry entry = entries[i];
                final AuditLogRow row = entry.row;
                return InkWell(
                  onTap: () => _showDetailDialog(context, l10n, entry),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: <Widget>[
                        SizedBox(
                          width: 145,
                          child: Text(displayTimestamp(row.createdAt)),
                        ),
                        SizedBox(
                          width: 160,
                          child: Text(
                            entry.userName ?? l10n.auditSystemUser,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Expanded(flex: 2, child: Text(row.action)),
                        Expanded(flex: 2, child: Text(row.entity)),
                        SizedBox(
                          width: 72,
                          child: Text(row.entityId?.toString() ?? '-'),
                        ),
                      ],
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

  void _showDetailDialog(
    BuildContext context,
    AppLocalizations l10n,
    AuditLogEntry entry,
  ) {
    final AuditLogRow row = entry.row;
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.auditDetailTitle),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '${displayTimestamp(row.createdAt)} • '
                  '${entry.userName ?? l10n.auditSystemUser} • '
                  '${row.action} (${row.entity}'
                  '${row.entityId != null ? ' #${row.entityId}' : ''})',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.auditOldData,
                  style: Theme.of(ctx).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                _JsonBox(raw: row.oldJson, emptyText: l10n.auditNoJsonData),
                const SizedBox(height: 12),
                Text(
                  l10n.auditNewData,
                  style: Theme.of(ctx).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                _JsonBox(raw: row.newJson, emptyText: l10n.auditNoJsonData),
              ],
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }
}

class _JsonBox extends StatelessWidget {
  const _JsonBox({required this.raw, required this.emptyText});

  final String? raw;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: SelectableText(
        _prettyJson(raw, emptyText),
        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
      ),
    );
  }

  static String _prettyJson(String? input, String emptyText) {
    if (input == null || input.trim().isEmpty) return emptyText;
    try {
      final Object? parsed = jsonDecode(input);
      return const JsonEncoder.withIndent('  ').convert(parsed);
    } catch (_) {
      return input;
    }
  }
}
