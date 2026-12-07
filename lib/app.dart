import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';

/// Root widget for AXIAL Billing.
class AxialApp extends StatelessWidget {
  const AxialApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AXIAL',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const Scaffold(body: Center(child: Text('AXIAL'))),
    );
  }
}
