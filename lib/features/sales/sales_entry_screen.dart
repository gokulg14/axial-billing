import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/logging/app_logger.dart';
import '../../core/session/permission.dart';
import '../../core/session/role.dart';
import '../../core/session/session_provider.dart';
import '../../data/database.dart';
import '../../services/company_service.dart';
import '../../services/print_service.dart';
import '../../services/sales_service.dart';
import '../../services/settings_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/invoice_lines_grid.dart';
import '../../widgets/search_field.dart';
import 'providers/sales_draft_notifier.dart';
import 'providers/sales_providers.dart';
import 'widgets/sales_entry_body.dart';
import 'widgets/sales_entry_header.dart';
import 'widgets/sales_print_actions.dart';

/// Fast keyboard- and scanner-friendly sales entry screen (`/sales/new` and `/sales/:id/edit`).
class SalesEntryScreen extends ConsumerStatefulWidget {
  const SalesEntryScreen({this.editInvoiceId, super.key});

  final int? editInvoiceId;

  @override
  ConsumerState<SalesEntryScreen> createState() => _SalesEntryScreenState();
}

class _SalesEntryScreenState extends ConsumerState<SalesEntryScreen> {
  final GlobalKey<SearchFieldState<ItemRow>> _itemSearchKey =
      GlobalKey<SearchFieldState<ItemRow>>();
  final TextEditingController _notesController = TextEditingController();
  bool _loadingEdit = false;
  String? _oneOffPrintKind;

  @override
  void initState() {
    super.initState();
    if (widget.editInvoiceId != null) {
      Future<void>.microtask(_loadInvoiceForEdit);
    } else {
      final SalesDraftState cur = ref.read(salesDraftProvider);
      _notesController.text = cur.notes;
      if (cur.isEditing) {
        Future<void>.microtask(
          () => ref.read(salesDraftProvider.notifier).newInvoice(),
        );
      }
    }
  }

  @override
  void didUpdateWidget(covariant SalesEntryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.editInvoiceId != widget.editInvoiceId) {
      if (widget.editInvoiceId != null) {
        Future<void>.microtask(_loadInvoiceForEdit);
      } else {
        Future<void>.microtask(
          () => ref.read(salesDraftProvider.notifier).newInvoice(),
        );
      }
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadInvoiceForEdit() async {
    final int? invoiceId = widget.editInvoiceId;
    if (invoiceId == null || !mounted) return;
    setState(() => _loadingEdit = true);
    try {
      final InvoiceDetail detail = await ref
          .read(salesServiceProvider)
          .get(invoiceId);
      if (!mounted) return;
      await ref.read(salesDraftProvider.notifier).loadForEdit(detail);
      if (!mounted) return;
      _notesController.text = detail.invoice.notes;
      _itemSearchKey.currentState?.focus();
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(
          context,
          localizedMessage(AppLocalizations.of(context), e),
          isError: true,
        );
        context.go('/sales');
      }
    } finally {
      if (mounted) setState(() => _loadingEdit = false);
    }
  }

  void _focusItemSearch() => _itemSearchKey.currentState?.focus();

  Future<void> _handleClear() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SalesDraftState draft = ref.read(salesDraftProvider);
    if (draft.lines.isNotEmpty) {
      final bool confirmed = await ConfirmDialog.show(
        context,
        title: l10n.salesClearTitle,
        message: l10n.salesClearConfirm,
      );
      if (!confirmed || !mounted) return;
    }
    await ref.read(salesDraftProvider.notifier).clear();
    if (!mounted) return;
    _notesController.text = '';
    if (widget.editInvoiceId != null) {
      context.go('/sales/new');
    } else {
      _focusItemSearch();
    }
  }

  Future<void> _handleSave({
    bool confirmClock = false,
    bool andPrint = false,
  }) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Role role = ref.read(sessionProvider)?.role ?? Role.user;
    final bool wasEditing = ref.read(salesDraftProvider).isEditing;
    try {
      final String defaultKind =
          ref.read(allSettingsProvider).value?['print_after_save_type'] ?? 'a4';
      final String chosenKind = _oneOffPrintKind ?? defaultKind;
      final SalesInvoiceRow saved = await ref
          .read(salesDraftProvider.notifier)
          .save(confirmClockWarning: confirmClock);
      if (!mounted) return;
      _notesController.text = '';
      setState(() => _oneOffPrintKind = null);
      if (andPrint) {
        await printSavedSalesInvoiceWithRetry(
          context,
          ref,
          invoiceId: saved.id,
          invoiceNo: saved.invoiceNo,
          kind: chosenKind == 'receipt' ? PrintKind.receipt : PrintKind.a4,
        );
        if (!mounted) return;
      } else {
        showAppToast(context, l10n.salesSavedWithNo(saved.invoiceNo));
      }
      if (wasEditing) {
        context.go('/sales');
      } else {
        _focusItemSearch();
      }
    } on AppException catch (e) {
      if (!mounted) return;
      if (e.key == 'errClockWrong' && role.can(Permission.editCancelSale)) {
        final bool ok = await ConfirmDialog.show(
          context,
          title: l10n.salesClockWarningTitle,
          message: l10n.salesClockWarningConfirm,
        );
        if (ok && mounted) {
          await _handleSave(confirmClock: true, andPrint: andPrint);
        }
        return;
      }
      showAppToast(context, localizedMessage(l10n, e), isError: true);
    } catch (e, st) {
      AppLogger.error('sales', 'Unexpected error saving invoice', e, st);
      if (mounted) showAppToast(context, l10n.errUnexpected, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SalesDraftState draft = ref.watch(salesDraftProvider);
    final SalesDraftNotifier notifier = ref.read(salesDraftProvider.notifier);
    final Role role = ref.watch(sessionProvider)?.role ?? Role.user;
    final DateTime today = ref.watch(clockProvider)();
    final SalesUiSettings ui =
        ref.watch(salesUiSettingsProvider).value ?? SalesUiSettings.defaults;
    final String defaultPrintKind =
        ref.watch(allSettingsProvider).value?['print_after_save_type'] ==
            'receipt'
        ? 'receipt'
        : 'a4';
    final String activePrintKind = _oneOffPrintKind ?? defaultPrintKind;
    final Map<int, TaxRateRow> taxRates = ref.watch(taxRatesByIdProvider);
    final bool setupComplete = ref.watch(setupCompleteProvider).value ?? true;

    final bool hasStockWarn = notifier.hasStockWarning(
      allowNegativeStock: ui.allowNegativeStock,
    );
    final bool canSave =
        setupComplete &&
        draft.lines.isNotEmpty &&
        draft.previewError == null &&
        !hasStockWarn &&
        !draft.saving &&
        !_loadingEdit;
    final List<GridLine> gridLines = buildSalesGridLines(
      l10n,
      draft,
      taxRates,
      ui,
    );

    return SalesEntryShortcuts(
      canSave: canSave,
      onFocusSearch: _focusItemSearch,
      onSave: _handleSave,
      onSaveAndPrint: () => _handleSave(andPrint: true),
      onClear: _handleClear,
      child: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (!setupComplete)
                SalesSetupBanner(
                  canOpenSetup: role.can(Permission.editSettings),
                  onOpenSetup: () => context.go('/setup'),
                ),
              if (draft.isEditing)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    l10n.salesEditingTitle(draft.editingInvoiceNo ?? ''),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              SalesEntryHeader(
                draft: draft,
                role: role,
                today: today,
                onPartyPicked: _focusItemSearch,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loadingEdit
                    ? const Center(child: CircularProgressIndicator())
                    : SalesEntryWorkspace(
                        itemSearchKey: _itemSearchKey,
                        draft: draft,
                        gridLines: gridLines,
                        ui: ui,
                        canSave: canSave,
                        notesController: _notesController,
                        onRefocusSearch: _focusItemSearch,
                        onSave: _handleSave,
                        onSaveAndPrint: () => _handleSave(andPrint: true),
                        saveAndPrintKind: activePrintKind,
                        onSaveAndPrintKindChanged: (String kind) =>
                            setState(() => _oneOffPrintKind = kind),
                        onClear: _handleClear,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
