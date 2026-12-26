import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/session/permission.dart';
import '../../../services/report_service.dart';

/// Immutable parameter key for [reportTableProvider].
class ReportQuery {
  const ReportQuery({
    required this.reportId,
    required this.from,
    required this.to,
  });

  final String reportId;
  final String from;
  final String to;

  @override
  bool operator ==(Object other) =>
      other is ReportQuery &&
      other.reportId == reportId &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(reportId, from, to);
}

/// Loads a [ReportTable] via [ReportService] keyed by `(reportId, from, to)`.
final reportTableProvider = FutureProvider.family<ReportTable, ReportQuery>((
  Ref ref,
  ReportQuery query,
) {
  final ReportService service = ref.watch(reportServiceProvider);
  switch (query.reportId) {
    case 'sales-register':
      return service.salesRegister(query.from, query.to);
    case 'purchase-register':
      return service.purchaseRegister(query.from, query.to);
    case 'gst-summary':
      return service.gstSummary(query.from, query.to);
    case 'hsn-summary':
      return service.hsnSummary(query.from, query.to);
    default:
      throw const AppException(
        'You are not allowed to do this.',
        key: 'errNotAllowed',
      );
  }
});

/// Metadata descriptor for each report card on [ReportsHubScreen].
class ReportDescriptor {
  const ReportDescriptor({
    required this.id,
    required this.permission,
    required this.title,
    required this.description,
  });

  final String id;
  final Permission permission;
  final String Function(AppLocalizations l10n) title;
  final String Function(AppLocalizations l10n) description;
}

/// Catalog of supported reports in display order.
final List<ReportDescriptor> kReportDescriptors = <ReportDescriptor>[
  ReportDescriptor(
    id: 'sales-register',
    permission: Permission.viewSalesRegister,
    title: (AppLocalizations l10n) => l10n.reportsSalesRegister,
    description: (AppLocalizations l10n) => l10n.reportsSalesRegisterDesc,
  ),
  ReportDescriptor(
    id: 'purchase-register',
    permission: Permission.viewPurchaseRegister,
    title: (AppLocalizations l10n) => l10n.reportsPurchaseRegister,
    description: (AppLocalizations l10n) => l10n.reportsPurchaseRegisterDesc,
  ),
  ReportDescriptor(
    id: 'gst-summary',
    permission: Permission.viewGstReports,
    title: (AppLocalizations l10n) => l10n.reportsGstSummary,
    description: (AppLocalizations l10n) => l10n.reportsGstSummaryDesc,
  ),
  ReportDescriptor(
    id: 'hsn-summary',
    permission: Permission.viewGstReports,
    title: (AppLocalizations l10n) => l10n.reportsHsnSummary,
    description: (AppLocalizations l10n) => l10n.reportsHsnSummaryDesc,
  ),
];

/// Returns the required [Permission] for a report route id, or `null` if unknown.
Permission? permissionForReportId(String reportId) {
  for (final ReportDescriptor d in kReportDescriptors) {
    if (d.id == reportId) return d.permission;
  }
  return null;
}

/// Resolves the localized display title for a report route id.
String reportTitleForId(AppLocalizations l10n, String reportId) {
  for (final ReportDescriptor d in kReportDescriptors) {
    if (d.id == reportId) return d.title(l10n);
  }
  return l10n.reportsTitle;
}
