import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';

/// Placeholder route screen for modules not yet built.
class RouterPlaceholderPage extends StatelessWidget {
  const RouterPlaceholderPage({required this.title, super.key});

  final String Function(AppLocalizations l10n) title;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Text(title(l10n), style: Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}

/// Access denied fallback route screen (`/not-allowed`).
class RouterNotAllowedPage extends StatelessWidget {
  const RouterNotAllowedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(l10n.notAllowedTitle, style: textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(l10n.notAllowedMessage, style: textTheme.bodyMedium),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go('/dashboard'),
              child: Text(l10n.backToDashboard),
            ),
          ],
        ),
      ),
    );
  }
}
