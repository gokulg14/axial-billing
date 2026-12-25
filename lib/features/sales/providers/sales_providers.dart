import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database.dart';
import '../../../services/settings_service.dart';
import '../../../services/tax_models.dart';
import '../../../services/tax_rate_service.dart';

export '../../../core/providers/clock_provider.dart';

/// Reactive map of tax rate `id` -> [TaxRateRow] for quick GST slab lookup.
final Provider<Map<int, TaxRateRow>> taxRatesByIdProvider =
    Provider<Map<int, TaxRateRow>>((Ref ref) {
      final List<TaxRateRow> rates =
          ref.watch(allTaxRatesProvider).value ?? <TaxRateRow>[];
      return <int, TaxRateRow>{for (final TaxRateRow r in rates) r.id: r};
    });

/// UI settings snapshot relevant to sales/purchase entry and grid formatting.
class SalesUiSettings {
  const SalesUiSettings({
    required this.discountMode,
    required this.allowNegativeStock,
    required this.pricesIncludeTax,
  });

  static const SalesUiSettings defaults = SalesUiSettings(
    discountMode: DiscountMode.percent,
    allowNegativeStock: false,
    pricesIncludeTax: false,
  );

  final DiscountMode discountMode;
  final bool allowNegativeStock;
  final bool pricesIncludeTax;
}

/// Reads sales UI settings through [SettingsService] and refreshes whenever
/// underlying settings change.
final FutureProvider<SalesUiSettings> salesUiSettingsProvider =
    FutureProvider<SalesUiSettings>((Ref ref) async {
      // Subscribe to stream updates so edits in Settings trigger a refresh.
      ref.watch(allSettingsProvider);
      final SettingsService settings = ref.watch(settingsServiceProvider);
      final String modeRaw = await settings.getString('discount_mode');
      final bool allowNeg = await settings.getBool('allow_negative_stock');
      final bool includeTax = await settings.getBool('prices_include_tax');
      return SalesUiSettings(
        discountMode: modeRaw == 'amount'
            ? DiscountMode.amount
            : DiscountMode.percent,
        allowNegativeStock: allowNeg,
        pricesIncludeTax: includeTax,
      );
    });
