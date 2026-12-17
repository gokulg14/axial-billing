import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database.dart';
import '../../../services/tax_rate_service.dart';
import 'tax_rate_dialog.dart';

/// Tax rate management table shared between Settings -> Tax Rates and Setup Wizard.
class TaxRatesTab extends ConsumerWidget {
  const TaxRatesTab({super.key});

  Future<void> _onAddOrEdit(
    BuildContext context,
    WidgetRef ref, {
    TaxRateRow? existing,
  }) async {
    final bool saved = await showTaxRateDialog(
      context,
      ref,
      existing: existing,
    );
    if (!saved || !context.mounted) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            existing == null ? l10n.taxRateAdded : l10n.taxRateUpdated,
          ),
        ),
      );
  }

  Future<void> _onToggleActive(
    BuildContext context,
    WidgetRef ref,
    TaxRateRow row,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool nextActive = row.isActive != 1;
    try {
      await ref.read(taxRateServiceProvider).setActive(row.id, nextActive);
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              nextActive ? l10n.taxRateEnabled : l10n.taxRateDisabled,
            ),
          ),
        );
    } on AppException catch (e) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(localizedMessage(l10n, e))));
    } catch (e, st) {
      AppLogger.error('tax', 'Failed toggling tax rate active state', e, st);
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l10n.errUnexpected)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<TaxRateRow>> ratesAsync = ref.watch(
      allTaxRatesProvider,
    );

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                l10n.settingsTabTaxRates,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _onAddOrEdit(context, ref),
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n.addTaxRate),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ratesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (Object error, StackTrace stack) =>
                  Center(child: Text(l10n.errUnexpected)),
              data: (List<TaxRateRow> rates) {
                return SingleChildScrollView(
                  child: DataTable(
                    columns: <DataColumn>[
                      DataColumn(label: Text(l10n.name)),
                      DataColumn(label: Text(l10n.percent)),
                      DataColumn(label: Text(l10n.status)),
                      DataColumn(label: Text(l10n.actions)),
                    ],
                    rows: rates.map((TaxRateRow r) {
                      final bool active = r.isActive == 1;
                      return DataRow(
                        cells: <DataCell>[
                          DataCell(Text(r.name)),
                          DataCell(
                            Text(
                              formatTaxPercent(r.percentX100),
                              style: AppTheme.amountTextStyle,
                            ),
                          ),
                          DataCell(
                            Text(
                              active ? l10n.active : l10n.inactive,
                              style: TextStyle(
                                color: active
                                    ? AppColors.success
                                    : Theme.of(context).colorScheme.outline,
                              ),
                            ),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                TextButton(
                                  onPressed: () =>
                                      _onAddOrEdit(context, ref, existing: r),
                                  child: Text(l10n.edit),
                                ),
                                const SizedBox(width: 8),
                                TextButton(
                                  onPressed: () =>
                                      _onToggleActive(context, ref, r),
                                  child: Text(
                                    active ? l10n.disableUser : l10n.enableUser,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
