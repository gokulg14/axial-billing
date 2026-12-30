import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Displays a 3-second toast notification with an optional action button.
void showAppToast(
  BuildContext context,
  String message, {
  bool isError = false,
  String? actionLabel,
  VoidCallback? onAction,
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
        action: actionLabel != null && onAction != null
            ? SnackBarAction(
                label: actionLabel,
                textColor: isError ? Colors.white : null,
                onPressed: onAction,
              )
            : null,
        content: Text(
          message,
          style: isError ? const TextStyle(color: Colors.white) : null,
        ),
      ),
    );
}
