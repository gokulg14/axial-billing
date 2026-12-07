import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:window_manager/window_manager.dart';

import 'app.dart';
import 'core/l10n/app_localizations.dart';
import 'core/logging/app_logger.dart';
import 'core/single_instance.dart';
import 'core/theme/app_theme.dart';
import 'data/database.dart';

// Kept open at process scope to hold the single-instance OS file lock until exit.
// ignore: unused_element
RandomAccessFile? _instanceLock;

Future<void> main() async {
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

      final RandomAccessFile? lock = await acquireSingleInstanceLock(dataDir);
      if (lock == null) {
        await windowManager.ensureInitialized();
        await windowManager.waitUntilReadyToShow(
          const WindowOptions(
            minimumSize: Size(480, 260),
            size: Size(480, 260),
            title: 'AXIAL Billing',
          ),
          () async {
            await windowManager.center();
            await windowManager.show();
          },
        );
        runApp(const _AlreadyRunningApp());
        return;
      }
      _instanceLock = lock;

      await windowManager.ensureInitialized();
      await windowManager.waitUntilReadyToShow(
        const WindowOptions(
          minimumSize: Size(1280, 720),
          title: 'AXIAL Billing',
        ),
        () async {
          await windowManager.maximize();
          await windowManager.show();
        },
      );

      AppLogger.info('app', 'AXIAL started');
      runApp(const ProviderScope(child: AxialApp()));
    },
    (Object error, StackTrace stack) {
      AppLogger.error('zone', 'Unhandled zone error', error, stack);
    },
  );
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
