import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/providers/clock_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../data/database.dart';
import '../../services/audit_log_service.dart';
import '../../widgets/date_field.dart';
import 'widgets/audit_entries_list.dart';

/// Read-only Audit Log viewer for Admin and Owner (`/audit`).
class AuditLogScreen extends ConsumerStatefulWidget {
  const AuditLogScreen({super.key});

  @override
  ConsumerState<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends ConsumerState<AuditLogScreen> {
  DateTime? _fromDate;
  DateTime? _toDate;
  int? _selectedUserId;
  bool _loaded = false;
  bool _loading = false;
  String? _errorText;
  List<AuditLogEntry> _entries = const <AuditLogEntry>[];
  List<UserRow> _users = const <UserRow>[];

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorText = null;
    });
    try {
      final AuditLogService service = ref.read(auditLogServiceProvider);
      final List<UserRow> users = _users.isEmpty
          ? await service.listFilterUsers()
          : _users;
      final List<AuditLogEntry> entries = await service.listEntries(
        from: _fromDate == null ? null : isoDate(_fromDate!),
        to: _toDate == null ? null : isoDate(_toDate!),
        userId: _selectedUserId,
      );
      if (mounted) {
        setState(() {
          _loaded = true;
          _users = users;
          _entries = entries;
        });
      }
    } on AppException catch (e) {
      if (mounted) {
        setState(
          () => _errorText = localizedMessage(AppLocalizations.of(context), e),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _errorText = AppLocalizations.of(context).errUnexpected);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DateTime now = ref.watch(clockProvider)();

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.auditTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Text(
                  l10n.auditLimitNote,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    SizedBox(
                      width: 155,
                      child: DateField(
                        label: l10n.salesFromDate,
                        value: _fromDate ?? now,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(now.year + 1, 12, 31),
                        onChanged: (DateTime d) {
                          setState(() => _fromDate = d);
                          _load();
                        },
                      ),
                    ),
                    SizedBox(
                      width: 155,
                      child: DateField(
                        label: l10n.salesToDate,
                        value: _toDate ?? now,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(now.year + 1, 12, 31),
                        onChanged: (DateTime d) {
                          setState(() => _toDate = d);
                          _load();
                        },
                      ),
                    ),
                    SizedBox(
                      width: 220,
                      child: DropdownButtonFormField<int?>(
                        initialValue: _selectedUserId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.auditFilterUser,
                        ),
                        items: <DropdownMenuItem<int?>>[
                          DropdownMenuItem<int?>(
                            value: null,
                            child: Text(l10n.auditAllUsers),
                          ),
                          for (final UserRow u in _users)
                            DropdownMenuItem<int?>(
                              value: u.id,
                              child: Text(u.fullName),
                            ),
                        ],
                        onChanged: (int? v) {
                          setState(() => _selectedUserId = v);
                          _load();
                        },
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _fromDate = null;
                          _toDate = null;
                          _selectedUserId = null;
                        });
                        _load();
                      },
                      child: Text(l10n.auditClearFilters),
                    ),
                  ],
                ),
              ),
            ),
            if (_errorText != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(_errorText!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 12),
            Expanded(
              child: _loading && !_loaded
                  ? const Center(child: CircularProgressIndicator())
                  : _entries.isEmpty
                  ? Card(
                      margin: EdgeInsets.zero,
                      child: Center(child: Text(l10n.auditNoEntries)),
                    )
                  : AuditEntriesList(entries: _entries),
            ),
          ],
        ),
      ),
    );
  }
}
