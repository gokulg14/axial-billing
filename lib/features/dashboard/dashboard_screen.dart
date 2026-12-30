import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/providers/clock_provider.dart';
import '../../core/session/permission.dart';
import '../../core/session/role.dart';
import '../../core/session/session_provider.dart';
import '../../services/dashboard_models.dart';
import '../../widgets/app_shell.dart';
import '../backup/providers/backup_providers.dart';
import 'providers/dashboard_provider.dart';
import 'widgets/dashboard_cards.dart';
import 'widgets/dashboard_panels.dart';

/// Main landing dashboard (`/dashboard`) displaying role-scoped KPIs, 7-day sales chart,
/// top items, low-stock preview, and quick action shortcuts.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Role role = ref.watch(sessionProvider)?.role ?? Role.user;
    final bool purchaseByUser =
        ref.watch(purchaseByUserProvider).value ?? false;
    final bool canCreatePurchase = role.can(
      Permission.createPurchase,
      purchaseByUser: purchaseByUser,
    );
    final bool canBackup = role.can(Permission.backupRestore);
    final AsyncValue<DateTime?> lastBackupAsync = canBackup
        ? ref.watch(lastBackupProvider)
        : const AsyncData<DateTime?>(null);
    final DateTime now = ref.watch(clockProvider)();
    final AsyncValue<DashboardData> asyncData = ref.watch(
      dashboardDataProvider,
    );

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  l10n.dashboardTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: () {
                    ref.invalidate(dashboardDataProvider);
                    if (canBackup) ref.invalidate(lastBackupProvider);
                  },
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(l10n.dashboardRefresh),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () => context.go('/sales/new'),
                  icon: const Icon(Icons.add_shopping_cart, size: 18),
                  label: Text(l10n.newSale),
                ),
                if (canCreatePurchase) ...<Widget>[
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: () => context.go('/purchases/new'),
                    icon: const Icon(Icons.inventory_outlined, size: 18),
                    label: Text(l10n.newPurchase),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: asyncData.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (Object error, StackTrace _) {
                  final String msg = error is AppException
                      ? localizedMessage(l10n, error)
                      : l10n.errUnexpected;
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(msg, style: TextStyle(color: colors.error)),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: () =>
                              ref.invalidate(dashboardDataProvider),
                          child: Text(l10n.dashboardRefresh),
                        ),
                      ],
                    ),
                  );
                },
                data: (DashboardData data) => SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (canBackup && lastBackupAsync.hasValue)
                        DashboardBackupReminderBanner(
                          lastBackup: lastBackupAsync.value,
                          now: now,
                          onOpenBackup: () => context.go('/backup'),
                        ),
                      DashboardSummaryCards(data: data),
                      const SizedBox(height: 16),
                      DashboardSalesChartCard(days: data.last7Days),
                      if (data.topItems != null || data.lowStockItems != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              if (data.topItems != null)
                                Expanded(
                                  child: DashboardTopItemsCard(
                                    items: data.topItems!,
                                  ),
                                ),
                              if (data.topItems != null &&
                                  data.lowStockItems != null)
                                const SizedBox(width: 16),
                              if (data.lowStockItems != null)
                                Expanded(
                                  child: DashboardLowStockCard(
                                    items: data.lowStockItems!,
                                    onOpenItems: () => context.go('/items'),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
