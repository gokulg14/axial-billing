import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/single_instance.dart';
import 'database.dart';

/// Provides the single application [AppDatabase] instance.
final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>((
  Ref ref,
) {
  final AppDatabase db = AppDatabase(openAxialConnection());
  ref.onDispose(db.close);
  return db;
});

/// Provides the local AXIAL data directory resolver (overridable in tests).
final Provider<Future<Directory> Function()> axialDataDirProvider =
    Provider<Future<Directory> Function()>((Ref _) => axialDataDir);

/// Holds the active single-instance lock file for clean release before restart.
final Provider<SingleInstanceLockHolder?> singleInstanceLockProvider =
    Provider<SingleInstanceLockHolder?>((Ref _) => null);
