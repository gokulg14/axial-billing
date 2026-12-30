import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/app_user.dart';
import '../../../core/session/permission.dart';
import '../../../core/session/session_provider.dart';
import '../../../data/database.dart';
import '../../../services/backup_service.dart';

/// Prompts for a backup folder path (`null` on cancel).
typedef BackupFolderPicker = Future<String?> Function();

/// Prompts for a `.db` backup file path (`null` on cancel).
typedef BackupDbFilePicker = Future<String?> Function();

/// Folder picker provider using `file_picker` 13 static API (overridable in tests).
final Provider<BackupFolderPicker> backupFolderPickerProvider =
    Provider<BackupFolderPicker>(
      (Ref _) => () async {
        final Uri? uri = await FilePicker.pickDirectory();
        return uri?.toFilePath();
      },
    );

/// Database file picker provider using `file_picker` 13 static API (overridable in tests).
final Provider<BackupDbFilePicker> backupFilePickerProvider =
    Provider<BackupDbFilePicker>(
      (Ref _) => () async {
        final PlatformFile? picked = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: <String>['db'],
        );
        return picked?.path;
      },
    );

/// Loads recent backup history rows for [BackupScreen].
final backupHistoryProvider = FutureProvider.autoDispose<List<BackupLogRow>>(
  (Ref ref) => ref.watch(backupServiceProvider).history(),
);

/// Loads the latest successful backup timestamp for [BackupScreen] and Dashboard reminders.
final lastBackupProvider = FutureProvider.autoDispose<DateTime?>((Ref ref) {
  final AppUser? user = ref.watch(sessionProvider);
  if (user == null || !user.role.can(Permission.backupRestore)) {
    return Future<DateTime?>.value(null);
  }
  return ref.watch(backupServiceProvider).lastBackup();
});

/// Probes available drive letters `D:`..`Z:` for USB backup shortcuts.
final usbDrivesProvider = FutureProvider.autoDispose<List<String>>(
  (Ref ref) => ref.watch(backupServiceProvider).usbDriveCandidates(),
);
