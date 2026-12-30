import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/logging/app_logger.dart';
import '../../core/providers/clock_provider.dart';
import '../../core/utils/dates.dart';
import '../../data/database.dart';
import '../../services/company_service.dart';
import '../../services/print_service.dart';
import '../../services/report_export_service.dart';
import '../../services/report_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/report_table_view.dart';
import 'providers/report_providers.dart';
import 'widgets/report_controls_bar.dart';

/// Reusable screen displaying any of the four GST/register reports (`/reports/:id`).
class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({required this.reportId, super.key});

  final String reportId;

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  ReportQuickRange _preset = ReportQuickRange.thisMonth;
  late DateTime _pendingFrom;
  late DateTime _pendingTo;
  late String _activeFrom;
  late String _activeTo;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _resetToThisMonth();
  }

  @override
  void didUpdateWidget(covariant ReportScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reportId != widget.reportId) {
      _resetToThisMonth();
    }
  }

  void _resetToThisMonth() {
    final DateTime now = ref.read(clockProvider)();
    final DateRange range = thisMonthRange(now);
    _preset = ReportQuickRange.thisMonth;
    _pendingFrom = DateTime.parse(range.from);
    _pendingTo = DateTime.parse(range.to);
    _activeFrom = range.from;
    _activeTo = range.to;
  }

  void _applyPreset(ReportQuickRange preset) {
    final DateTime now = ref.read(clockProvider)();
    DateRange? range;
    switch (preset) {
      case ReportQuickRange.today:
        range = todayRange(now);
      case ReportQuickRange.thisMonth:
        range = thisMonthRange(now);
      case ReportQuickRange.lastMonth:
        range = lastMonthRange(now);
      case ReportQuickRange.thisFy:
        range = thisFinancialYearRange(now);
      case ReportQuickRange.custom:
        setState(() => _preset = ReportQuickRange.custom);
        return;
    }
    setState(() {
      _preset = preset;
      _pendingFrom = DateTime.parse(range!.from);
      _pendingTo = DateTime.parse(range.to);
      _activeFrom = range.from;
      _activeTo = range.to;
    });
  }

  void _onShow() {
    final String nextFrom = isoDate(_pendingFrom);
    final String nextTo = isoDate(_pendingTo);
    if (nextFrom == _activeFrom && nextTo == _activeTo) {
      ref.invalidate(
        reportTableProvider(
          ReportQuery(
            reportId: widget.reportId,
            from: _activeFrom,
            to: _activeTo,
          ),
        ),
      );
      return;
    }
    setState(() {
      _activeFrom = nextFrom;
      _activeTo = nextTo;
    });
  }

  Future<void> _export(ReportTable table, {required bool isPdf}) async {
    if (_exporting) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _exporting = true);
    try {
      final ReportExportService exporter = ref.read(
        reportExportServiceProvider,
      );
      final File? saved;
      if (isPdf) {
        final CompanyRow? company = await ref
            .read(companyServiceProvider)
            .get();
        saved = await exporter.exportPdf(
          table,
          company,
          _activeFrom,
          _activeTo,
        );
      } else {
        saved = await exporter.exportCsv(table, _activeFrom, _activeTo);
      }
      if (!mounted || saved == null) return;
      showAppToast(context, l10n.reportsExportSuccess(p.basename(saved.path)));
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    } catch (e, st) {
      AppLogger.error('reports', 'Unexpected report export failure', e, st);
      if (mounted) {
        showAppToast(context, l10n.errUnexpected, isError: true);
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _onPrint(ReportTable table) async {
    if (_exporting) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _exporting = true);
    try {
      await ref
          .read(printServiceProvider)
          .printReport(table, _activeFrom, _activeTo);
      if (!mounted) return;
      showAppToast(context, l10n.printSent);
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    } catch (e, st) {
      AppLogger.error('reports', 'Unexpected report print failure', e, st);
      if (mounted) {
        showAppToast(context, l10n.errUnexpected, isError: true);
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DateTime now = ref.watch(clockProvider)();
    final DateTime maxDate = DateTime(now.year, now.month, now.day);
    final DateTime minDate = DateTime(2000, 1, 1);

    final ReportQuery query = ReportQuery(
      reportId: widget.reportId,
      from: _activeFrom,
      to: _activeTo,
    );
    final AsyncValue<ReportTable> asyncTable = ref.watch(
      reportTableProvider(query),
    );
    final ReportTable? loadedTable = asyncTable.isLoading || asyncTable.hasError
        ? null
        : asyncTable.value;

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                IconButton(
                  tooltip: l10n.back,
                  onPressed: () => context.go('/reports'),
                  icon: const Icon(Icons.arrow_back),
                ),
                const SizedBox(width: 6),
                Text(
                  reportTitleForId(l10n, widget.reportId),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 12),
            ReportControlsBar(
              selectedPreset: _preset,
              fromDate: _pendingFrom,
              toDate: _pendingTo,
              minDate: minDate,
              maxDate: maxDate,
              canExport: loadedTable != null,
              exporting: _exporting,
              onSelectPreset: _applyPreset,
              onFromChanged: (DateTime d) => setState(() {
                _preset = ReportQuickRange.custom;
                _pendingFrom = d;
              }),
              onToChanged: (DateTime d) => setState(() {
                _preset = ReportQuickRange.custom;
                _pendingTo = d;
              }),
              onShow: _onShow,
              onExportPdf: () {
                if (loadedTable != null) _export(loadedTable, isPdf: true);
              },
              onExportCsv: () {
                if (loadedTable != null) _export(loadedTable, isPdf: false);
              },
              onPrint: () {
                if (loadedTable != null) _onPrint(loadedTable);
              },
            ),
            const SizedBox(height: 12),
            Expanded(
              child: asyncTable.when(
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
                          onPressed: _onShow,
                          child: Text(l10n.reportsShowBtn),
                        ),
                      ],
                    ),
                  );
                },
                data: (ReportTable table) => ReportTableView(table),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
