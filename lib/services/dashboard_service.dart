import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers/clock_provider.dart';
import '../core/session/app_user.dart';
import '../core/session/permission.dart';
import '../core/session/session.dart';
import '../core/utils/dates.dart';
import '../core/utils/money.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/repositories/dashboard_repository.dart';
import '../data/repositories/item_repository.dart';
import 'dashboard_models.dart';

export 'dashboard_models.dart';

/// Loads dashboard summary metrics, 7-day trend, top items, and low-stock preview.
class DashboardService {
  DashboardService(
    AppDatabase db, {
    DashboardRepository? dashboardRepo,
    ItemRepository? itemRepo,
    DateTime Function()? clock,
  }) : _repo = dashboardRepo ?? DashboardRepository(db),
       _items = itemRepo ?? ItemRepository(db),
       _clock = clock ?? DateTime.now;

  final DashboardRepository _repo;
  final ItemRepository _items;
  final DateTime Function() _clock;

  /// Loads role-filtered dashboard data using the injected clock. Requires an authenticated user.
  Future<DashboardData> load() async {
    final AppUser actor = Session.requireUser();
    final DateTime now = _clock();
    final DateTime cleanToday = DateTime(now.year, now.month, now.day);
    final String todayIso = isoDate(cleanToday);
    final DateRange month = thisMonthRange(cleanToday);
    final DateTime sevenDaysStart = cleanToday.subtract(
      const Duration(days: 6),
    );
    final String start7Iso = isoDate(sevenDaysStart);

    final ({int total, int taxable, int count}) todaySales = await _repo
        .salesSummary(todayIso, todayIso);
    final ({int total, int taxable, int count}) monthSales = await _repo
        .salesSummary(month.from, month.to);
    final Map<String, int> byDay = await _repo.dailySalesTotals(
      start7Iso,
      todayIso,
    );
    final List<DayTotal> last7Days = List<DayTotal>.generate(7, (int i) {
      final String d = isoDate(sevenDaysStart.add(Duration(days: i)));
      return DayTotal(date: d, total: byDay[d] ?? 0);
    });

    final bool canProfit = actor.role.can(Permission.viewDashboardProfit);
    if (!canProfit) {
      return DashboardData(
        todaySales: todaySales.total,
        monthSales: monthSales.total,
        todayInvoices: todaySales.count,
        monthInvoices: monthSales.count,
        monthTaxableSales: monthSales.taxable,
        todayPurchases: null,
        monthPurchases: null,
        todayProfit: null,
        monthProfit: null,
        monthMarginX10: null,
        lowStockCount: null,
        lowStockItems: null,
        last7Days: last7Days,
        topItems: null,
      );
    }

    final int todayPurchases = await _repo.purchaseTotal(todayIso, todayIso);
    final int monthPurchases = await _repo.purchaseTotal(month.from, month.to);
    final int todayProfit = await _repo.grossProfit(todayIso, todayIso);
    final int monthProfit = await _repo.grossProfit(month.from, month.to);
    final int monthMarginX10 = _computeMarginX10(
      profit: monthProfit,
      taxableSales: monthSales.taxable,
    );
    final List<ItemRow> lowStock = await _items.lowStock();
    final List<TopItem> topItems = await _repo.topSellingItems(
      month.from,
      month.to,
    );

    return DashboardData(
      todaySales: todaySales.total,
      monthSales: monthSales.total,
      todayInvoices: todaySales.count,
      monthInvoices: monthSales.count,
      monthTaxableSales: monthSales.taxable,
      todayPurchases: todayPurchases,
      monthPurchases: monthPurchases,
      todayProfit: todayProfit,
      monthProfit: monthProfit,
      monthMarginX10: monthMarginX10,
      lowStockCount: lowStock.length,
      lowStockItems: lowStock.take(5).toList(),
      last7Days: last7Days,
      topItems: topItems,
    );
  }

  int _computeMarginX10({required int profit, required int taxableSales}) {
    if (taxableSales == 0) {
      return 0;
    }
    final int absProfit = profit.abs();
    // Use divRoundHalfUp when absProfit * 1000 fits comfortably inside signed 64-bit int.
    final int magnitude = absProfit <= 9000000000000000
        ? divRoundHalfUp(absProfit * 1000, taxableSales)
        : ((BigInt.from(absProfit) * BigInt.from(1000) +
                      (BigInt.from(taxableSales) ~/ BigInt.two)) ~/
                  BigInt.from(taxableSales))
              .toInt();
    return profit < 0 ? -magnitude : magnitude;
  }
}

/// Provides the application [DashboardService].
final Provider<DashboardService> dashboardServiceProvider =
    Provider<DashboardService>(
      (Ref ref) => DashboardService(
        ref.watch(appDatabaseProvider),
        dashboardRepo: ref.watch(dashboardRepositoryProvider),
        itemRepo: ref.watch(itemRepositoryProvider),
        clock: ref.watch(clockProvider),
      ),
    );
