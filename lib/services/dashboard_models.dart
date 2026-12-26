import '../data/database.dart';

/// Daily sales grand total point used by the dashboard 7-day bar chart.
class DayTotal {
  const DayTotal({required this.date, required this.total});

  final String date;
  final int total;
}

/// Top-selling item summary for the current calendar month.
class TopItem {
  const TopItem({
    required this.name,
    required this.qtyMilli,
    required this.amount,
  });

  final String name;
  final int qtyMilli;
  final int amount;
}

/// Summary metrics, 7-day trend, top items, and low-stock preview for the dashboard.
class DashboardData {
  const DashboardData({
    required this.todaySales,
    required this.monthSales,
    required this.todayInvoices,
    required this.monthInvoices,
    required this.monthTaxableSales,
    required this.todayPurchases,
    required this.monthPurchases,
    required this.todayProfit,
    required this.monthProfit,
    required this.monthMarginX10,
    required this.lowStockCount,
    required this.lowStockItems,
    required this.last7Days,
    required this.topItems,
  });

  final int todaySales;
  final int monthSales;
  final int todayInvoices;
  final int monthInvoices;
  final int monthTaxableSales;
  final int? todayPurchases;
  final int? monthPurchases;
  final int? todayProfit;
  final int? monthProfit;
  final int? monthMarginX10;
  final int? lowStockCount;
  final List<ItemRow>? lowStockItems;
  final List<DayTotal> last7Days;
  final List<TopItem>? topItems;
}
