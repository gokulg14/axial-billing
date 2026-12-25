import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Displays a 3-second toast notification after clearing any queued snackbars.
void showAppToast(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) {
    return;
  }
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
        backgroundColor: isError ? AppColors.error : null,
        content: Text(
          message,
          style: isError ? const TextStyle(color: Colors.white) : null,
        ),
      ),
    );
}
