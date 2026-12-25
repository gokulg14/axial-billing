import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/logging/app_logger.dart';
import '../../core/providers/clock_provider.dart';
import '../../core/session/permission.dart';
import '../../core/session/role.dart';
import '../../core/session/session_provider.dart';
import '../../core/utils/dates.dart';
import '../../services/purchase_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/cancel_document_dialog.dart';
import 'widgets/purchase_detail_dialog.dart';
import 'widgets/purchases_list_bars.dart';
import 'widgets/purchases_list_table.dart';

class _NewPurchaseIntent extends Intent {
  const _NewPurchaseIntent();
}

class _FocusSearchIntent extends Intent {
  const _FocusSearchIntent();
}

/// Purchase register screen (`/purchases`) with date/status/search filters and View/Edit/Cancel actions.
class PurchasesListScreen extends ConsumerStatefulWidget {
  const PurchasesListScreen({super.key});

  @override
  ConsumerState<PurchasesListScreen> createState() =>
      _PurchasesListScreenState();
}

class _PurchasesListScreenState extends ConsumerState<PurchasesListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  late DateTime _fromDate;
  late DateTime _toDate;
  String _statusFilter = '';
  bool _loading = true;
  String? _errorText;
  List<PurchaseListRow> _rows = <PurchaseListRow>[];

  @override
  void initState() {
    super.initState();
    final DateTime now = ref.read(clockProvider)();
    _toDate = DateTime(now.year, now.month, now.day);
    _fromDate = DateTime(now.year, now.month, 1);
    Future<void>.microtask(_load);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorText = null;
    });
    try {
      final List<PurchaseListRow> results = await ref
          .read(purchaseServiceProvider)
          .list(
            from: isoDate(_fromDate),
            to: isoDate(_toDate),
            search: _searchController.text,
            status: _statusFilter.isEmpty ? null : _statusFilter,
            limit: 200,
          );
      if (!mounted) return;
      setState(() => _rows = results);
    } on AppException catch (e) {
      if (mounted) {
        setState(
          () => _errorText = localizedMessage(AppLocalizations.of(context), e),
        );
      }
    } catch (e, st) {
      AppLogger.error('purchases', 'Failed loading purchases list', e, st);
      if (mounted) {
        setState(() => _errorText = AppLocalizations.of(context).errUnexpected);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _onView(PurchaseListRow item, bool canEditCancel) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      final PurchaseDetail detail = await ref
          .read(purchaseServiceProvider)
          .get(item.purchase.id);
      if (!mounted) return;
      final InvoiceDetailAction action = await showPurchaseDetailDialog(
        context,
        detail: detail,
        canEditCancel: canEditCancel,
      );
      if (!mounted) return;
      if (action == InvoiceDetailAction.edit) {
        context.go('/purchases/${item.purchase.id}/edit');
      } else if (action == InvoiceDetailAction.cancel) {
        await _onCancel(item);
      }
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    }
  }

  Future<void> _onCancel(PurchaseListRow item) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool ok = await showCancelDocumentDialog(
      context,
      title: '${l10n.purchasesCancelTitle} (${item.purchase.entryNo})',
      reasonLabel: l10n.salesCancelReasonLabel,
      confirmLabel: l10n.purchasesCancelConfirm,
      successMessage: l10n.purchasesCancelledDone,
      logArea: 'purchases',
      showErrorToast: true,
      onConfirm: (String reason) =>
          ref.read(purchaseServiceProvider).cancel(item.purchase.id, reason),
    );
    if (ok && mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Role role = ref.watch(sessionProvider)?.role ?? Role.user;
    final bool canEditCancel = role.can(Permission.editCancelPurchase);
    final DateTime today = ref.watch(clockProvider)();
    final DateTime maxDate = DateTime(today.year, today.month, today.day);
    final DateTime minDate = DateTime(2000, 1, 1);

    int activeTotal = 0;
    for (final PurchaseListRow r in _rows) {
      if (r.purchase.status == 'active') {
        activeTotal += r.purchase.grandTotal;
      }
    }

    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.keyN, control: true):
            _NewPurchaseIntent(),
        SingleActivator(LogicalKeyboardKey.keyF, control: true):
            _FocusSearchIntent(),
        SingleActivator(LogicalKeyboardKey.f3): _FocusSearchIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _NewPurchaseIntent: CallbackAction<_NewPurchaseIntent>(
            onInvoke: (_) {
              context.go('/purchases/new');
              return null;
            },
          ),
          _FocusSearchIntent: CallbackAction<_FocusSearchIntent>(
            onInvoke: (_) {
              _searchFocus.requestFocus();
              return null;
            },
          ),
        },
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      l10n.purchasesTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: () => context.go('/purchases/new'),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.purchasesNewBtn),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PurchasesListFilterBar(
                  fromDate: _fromDate,
                  toDate: _toDate,
                  minDate: minDate,
                  maxDate: maxDate,
                  statusFilter: _statusFilter,
                  searchController: _searchController,
                  searchFocus: _searchFocus,
                  onFromChanged: (DateTime d) {
                    _fromDate = d;
                    _load();
                  },
                  onToChanged: (DateTime d) {
                    _toDate = d;
                    _load();
                  },
                  onStatusChanged: (String val) {
                    _statusFilter = val;
                    _load();
                  },
                  onSearchChanged: _load,
                ),
                const SizedBox(height: 12),
                Expanded(child: _buildBody(l10n, colors, canEditCancel)),
                const SizedBox(height: 8),
                PurchasesListFooter(
                  rowCount: _rows.length,
                  activeTotalPaise: activeTotal,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    AppLocalizations l10n,
    ColorScheme colors,
    bool canEditCancel,
  ) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorText != null) {
      return Center(
        child: Text(_errorText!, style: TextStyle(color: colors.error)),
      );
    }
    if (_rows.isEmpty) {
      return Center(child: Text(l10n.purchasesNoPurchasesFound));
    }
    return PurchasesListTable(
      rows: _rows,
      canEditCancel: canEditCancel,
      onView: (PurchaseListRow row) => _onView(row, canEditCancel),
      onEdit: (PurchaseListRow row) =>
          context.go('/purchases/${row.purchase.id}/edit'),
      onCancel: _onCancel,
    );
  }
}
