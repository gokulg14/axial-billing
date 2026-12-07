import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();
  await windowManager.waitUntilReadyToShow(
    const WindowOptions(minimumSize: Size(1280, 720), title: 'AXIAL Billing'),
    () async {
      await windowManager.maximize();
      await windowManager.show();
    },
  );
  runApp(const ProviderScope(child: AxialApp()));
}
