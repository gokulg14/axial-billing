import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers/clock_provider.dart';
import '../data/providers.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/party_repository.dart';
import '../data/repositories/purchase_repository.dart';
import '../data/repositories/tax_rate_repository.dart';
import 'audit_service.dart';
import 'company_service.dart';
import 'number_series_service.dart';
import 'purchase_service.dart';
import 'sales_providers.dart';
import 'settings_service.dart';
import 'stock_service.dart';

/// Provides the application [PurchaseService].
final Provider<PurchaseService> purchaseServiceProvider =
    Provider<PurchaseService>(
      (Ref ref) => PurchaseService(
        ref.watch(appDatabaseProvider),
        ref.watch(stockServiceProvider),
        ref.watch(numberSeriesServiceProvider),
        ref.watch(auditServiceProvider),
        ref.watch(taxServiceProvider),
        ref.watch(settingsServiceProvider),
        ref.watch(companyServiceProvider),
        purchaseRepo: ref.watch(purchaseRepositoryProvider),
        itemRepo: ref.watch(itemRepositoryProvider),
        partyRepo: ref.watch(partyRepositoryProvider),
        taxRateRepo: ref.watch(taxRateRepositoryProvider),
        clock: ref.watch(clockProvider),
      ),
    );
