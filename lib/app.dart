import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/l10n/app_localizations.dart';
import 'core/l10n/locale_provider.dart';
import 'core/router/app_router.dart';
import 'core/startup_restore.dart';
import 'core/theme/app_theme.dart';

/// Root widget for AXIAL Billing.
class AxialApp extends ConsumerStatefulWidget {
  const AxialApp({super.key});

  @override
  ConsumerState<AxialApp> createState() => _AxialAppState();
}

class _AxialAppState extends ConsumerState<AxialApp> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  bool _restoreToastShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showRestoreOutcome());
  }

  void _showRestoreOutcome() {
    if (!mounted || _restoreToastShown) return;
    final RestoreOutcome? outcome = ref.read(initialRestoreOutcomeProvider);
    if (outcome == null || !outcome.attempted) return;
    _restoreToastShown = true;
    final BuildContext? ctx = _messengerKey.currentContext;
    if (ctx == null) return;
    final AppLocalizations l10n = AppLocalizations.of(ctx);
    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
        backgroundColor: outcome.ok ? null : AppColors.error,
        content: Text(
          outcome.ok ? l10n.restoreCompletedToast : l10n.restoreFailedToast,
          style: outcome.ok ? null : const TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Locale locale = ref.watch(localeProvider);
    final GoRouter router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      scaffoldMessengerKey: _messengerKey,
      onGenerateTitle: (BuildContext context) =>
          AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(locale: locale),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
    );
  }
}
