import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/dashboard_service.dart';

/// Auto-disposed dashboard snapshot so returning to `/dashboard` always refreshes totals.
final dashboardDataProvider = FutureProvider.autoDispose<DashboardData>(
  (Ref ref) => ref.watch(dashboardServiceProvider).load(),
);
