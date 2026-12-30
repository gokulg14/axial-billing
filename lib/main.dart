import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:window_manager/window_manager.dart';

import 'app.dart';
import 'core/l10n/app_localizations.dart';
import 'core/l10n/locale_provider.dart';
import 'core/logging/app_logger.dart';
import 'core/single_instance.dart';
import 'core/startup_restore.dart';
import 'core/theme/app_theme.dart';
import 'data/database.dart';
import 'data/providers.dart';

Future<void> main(List<String> args) async {
  await runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      final Directory dataDir = await axialDataDir();
      AppLogger.init(Directory(p.join(dataDir.path, 'logs')));

      FlutterError.onError = (FlutterErrorDetails details) {
        AppLogger.error(
          'flutter',
          details.exceptionAsString(),
          details.exception,
          details.stack,
        );
        FlutterError.presentError(details);
      };

      PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
        AppLogger.error('platform', 'Uncaught platform error', error, stack);
        return true;
      };

      final bool restarted = args.contains('--restarted');
      final RandomAccessFile? lock = await acquireSingleInstanceLock(
        dataDir,
        maxAttempts: restarted ? 20 : 1,
        retryDelay: const Duration(milliseconds: 500),
      );
      if (lock == null) {
        runApp(const _AlreadyRunningApp());
        _scheduleWindowSetup(maximize: false);
        return;
      }
      final SingleInstanceLockHolder lockHolder = SingleInstanceLockHolder(
        lock,
      );

      await applyPendingRestore(dataDir);

      final AppDatabase db = AppDatabase(openAxialConnection());
      final Locale initialLocale = await loadSavedLocale(db);
      final RestoreOutcome? restoreOutcome = await consumeRestoreResult(
        db,
        dataDir,
      );

      AppLogger.info('app', 'AXIAL started');
      runApp(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWith((Ref ref) {
              ref.onDispose(db.close);
              return db;
            }),
            initialLocaleProvider.overrideWithValue(initialLocale),
            singleInstanceLockProvider.overrideWithValue(lockHolder),
            initialRestoreOutcomeProvider.overrideWithValue(restoreOutcome),
          ],
          child: const AxialApp(),
        ),
      );
      _scheduleWindowSetup(maximize: true);
    },
    (Object error, StackTrace stack) {
      AppLogger.error('zone', 'Unhandled zone error', error, stack);
    },
  );
}

void _scheduleWindowSetup({required bool maximize}) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_configureWindow(maximize: maximize));
  });
}

Future<void> _configureWindow({required bool maximize}) async {
  try {
    await windowManager.ensureInitialized();
    if (maximize) {
      await windowManager.setMinimumSize(const Size(1280, 720));
    } else {
      await windowManager.setMinimumSize(const Size(480, 260));
      await windowManager.setSize(const Size(480, 260));
      await windowManager.center();
    }
    await windowManager.setTitle('AXIAL Billing');
    await windowManager.show();
    if (maximize) {
      await windowManager.maximize();
    }
    await windowManager.focus();
  } catch (e, st) {
    AppLogger.error('window', 'Failed to configure desktop window', e, st);
  }
}

class _AlreadyRunningApp extends StatelessWidget {
  const _AlreadyRunningApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (BuildContext context) {
          final AppLocalizations l10n = AppLocalizations.of(context);
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(l10n.errAlreadyRunning, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => exit(0),
                      child: Text(l10n.confirm),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
