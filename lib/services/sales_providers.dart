import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers/clock_provider.dart';
import '../data/providers.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/party_repository.dart';
import '../data/repositories/sales_repository.dart';
import '../data/repositories/tax_rate_repository.dart';
import 'audit_service.dart';
import 'company_service.dart';
import 'number_series_service.dart';
import 'sales_service.dart';
import 'settings_service.dart';
import 'stock_service.dart';
import 'tax_service.dart';

/// Provides the pure-Dart [TaxService].
final Provider<TaxService> taxServiceProvider = Provider<TaxService>(
  (Ref ref) => const TaxService(),
);

/// Provides the application [SalesService].
final Provider<SalesService> salesServiceProvider = Provider<SalesService>(
  (Ref ref) => SalesService(
    ref.watch(appDatabaseProvider),
    ref.watch(stockServiceProvider),
    ref.watch(numberSeriesServiceProvider),
    ref.watch(auditServiceProvider),
    ref.watch(taxServiceProvider),
    ref.watch(settingsServiceProvider),
    ref.watch(companyServiceProvider),
    salesRepo: ref.watch(salesRepositoryProvider),
    itemRepo: ref.watch(itemRepositoryProvider),
    partyRepo: ref.watch(partyRepositoryProvider),
    taxRateRepo: ref.watch(taxRateRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);
