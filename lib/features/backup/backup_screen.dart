import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/logging/app_logger.dart';
import '../../core/startup_restore.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../services/backup_service.dart';
import '../../services/settings_service.dart';
import '../../widgets/app_toast.dart';
import 'providers/backup_providers.dart';
import 'widgets/backup_cards.dart';
import 'widgets/backup_restore_dialog.dart';

/// Backup creation, USB drive shortcuts, backup history, and database restore screen (`/backup`).
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  String _selectedFolder = '';
  bool _initializedFolder = false;
  bool _busy = false;

  Future<void> _chooseFolder() async {
    final String? picked = await ref.read(backupFolderPickerProvider)();
    if (picked != null && picked.trim().isNotEmpty && mounted) {
      setState(() => _selectedFolder = picked.trim());
    }
  }

  Future<void> _runBackup() async {
    if (_busy) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    String folderPath = _selectedFolder.trim();
    if (folderPath.isEmpty) {
      final String? picked = await ref.read(backupFolderPickerProvider)();
      if (picked == null || picked.trim().isEmpty) return;
      folderPath = picked.trim();
      if (mounted) setState(() => _selectedFolder = folderPath);
    }

    setState(() => _busy = true);
    try {
      final File created = await ref
          .read(backupServiceProvider)
          .backupTo(Directory(folderPath));
      ref.invalidate(backupHistoryProvider);
      ref.invalidate(lastBackupProvider);
      if (mounted) {
        showAppToast(context, l10n.infoBackupDone(p.basename(created.path)));
      }
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    } catch (e, st) {
      AppLogger.error('backup', 'Backup failed', e, st);
      if (mounted) showAppToast(context, l10n.errUnexpected, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startRestore() async {
    if (_busy) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? pickedPath = await ref.read(backupFilePickerProvider)();
    if (pickedPath == null || pickedPath.trim().isEmpty || !mounted) return;

    final File file = File(pickedPath.trim());
    setState(() => _busy = true);
    BackupCheck check;
    int sizeBytes;
    DateTime modifiedAt;
    try {
      check = await ref.read(backupServiceProvider).validateBackup(file);
      if (!check.ok) {
        throw AppException(
          check.reason ?? 'Invalid backup file.',
          key: check.reasonKey ?? 'errRestoreInvalid',
        );
      }
      final FileStat stat = file.statSync();
      sizeBytes = stat.size;
      modifiedAt = stat.modified;
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
      return;
    } catch (e, st) {
      AppLogger.error('backup', 'Backup validation failed', e, st);
      if (mounted) {
        setState(() => _busy = false);
        showAppToast(context, l10n.errUnexpected, isError: true);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);

    final bool staged = await BackupRestoreConfirmDialog.show(
      context,
      file: file,
      check: check,
      fileSizeBytes: sizeBytes,
      modifiedAt: modifiedAt,
      onConfirm: (String typed) => ref
          .read(backupServiceProvider)
          .requestRestore(file, typedConfirmation: typed),
    );
    if (!staged) return;

    await ref.read(appDatabaseProvider).close();
    await ref.read(appRestarterProvider)();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Map<String, String>? settingsMap = ref
        .watch(allSettingsProvider)
        .value;
    if (!_initializedFolder && settingsMap != null) {
      _initializedFolder = true;
      _selectedFolder = settingsMap['backup_folder'] ?? '';
    }
    final AsyncValue<List<BackupLogRow>> historyAsync = ref.watch(
      backupHistoryProvider,
    );
    final AsyncValue<List<String>> drivesAsync = ref.watch(usbDrivesProvider);

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.backupTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              BackupSecurityBanner(text: l10n.backupUnencryptedNote),
              const SizedBox(height: 12),
              LastBackupCard(historyAsync: historyAsync),
              const SizedBox(height: 12),
              BackupActionsCard(
                selectedFolder: _selectedFolder,
                drives: drivesAsync.value ?? const <String>[],
                busy: _busy,
                onSelectDrive: (String root) =>
                    setState(() => _selectedFolder = root),
                onChooseFolder: _chooseFolder,
                onBackupNow: _runBackup,
                onRestore: _startRestore,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.backupRecentTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              historyAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (Object _, StackTrace _) => Text(
                  l10n.errUnexpected,
                  style: TextStyle(color: colors.error),
                ),
                data: (List<BackupLogRow> rows) =>
                    BackupHistoryTable(rows: rows),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
