import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database.dart';

/// Provides the single application [AppDatabase] instance.
final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>((
  Ref ref,
) {
  final AppDatabase db = AppDatabase(openAxialConnection());
  ref.onDispose(db.close);
  return db;
});
