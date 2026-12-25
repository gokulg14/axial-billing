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
import '../../services/purchase_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/invoice_lines_grid.dart';
import '../../widgets/search_field.dart';
import '../sales/widgets/sales_entry_body.dart' show SalesSetupBanner;
import 'providers/purchase_draft_notifier.dart';
import 'providers/purchase_providers.dart';
import 'widgets/purchase_entry_body.dart';
import 'widgets/purchase_entry_header.dart';

/// Fast keyboard- and scanner-friendly purchase entry screen (`/purchases/new` and `/purchases/:id/edit`).
class PurchaseEntryScreen extends ConsumerStatefulWidget {
  const PurchaseEntryScreen({this.editPurchaseId, super.key});

  final int? editPurchaseId;

  @override
  ConsumerState<PurchaseEntryScreen> createState() =>
      _PurchaseEntryScreenState();
}

class _PurchaseEntryScreenState extends ConsumerState<PurchaseEntryScreen> {
  final GlobalKey<SearchFieldState<ItemRow>> _itemSearchKey =
      GlobalKey<SearchFieldState<ItemRow>>();
  final TextEditingController _supplierInvController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  bool _loadingEdit = false;

  @override
  void initState() {
    super.initState();
    if (widget.editPurchaseId != null) {
      Future<void>.microtask(_loadPurchaseForEdit);
    } else {
      final PurchaseDraftState cur = ref.read(purchaseDraftProvider);
      _supplierInvController.text = cur.supplierInvoiceNo;
      _notesController.text = cur.notes;
      if (cur.isEditing) {
        Future<void>.microtask(_resetToNewPurchase);
      }
    }
  }

  @override
  void didUpdateWidget(covariant PurchaseEntryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.editPurchaseId != widget.editPurchaseId) {
      if (widget.editPurchaseId != null) {
        Future<void>.microtask(_loadPurchaseForEdit);
      } else {
        Future<void>.microtask(_resetToNewPurchase);
      }
    }
  }

  @override
  void dispose() {
    _supplierInvController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _resetToNewPurchase() async {
    await ref.read(purchaseDraftProvider.notifier).newPurchase();
    if (!mounted) return;
    _supplierInvController.text = '';
    _notesController.text = '';
  }

  Future<void> _loadPurchaseForEdit() async {
    final int? purchaseId = widget.editPurchaseId;
    if (purchaseId == null || !mounted) return;
    setState(() => _loadingEdit = true);
    try {
      final PurchaseDetail detail = await ref
          .read(purchaseServiceProvider)
          .get(purchaseId);
      if (!mounted) return;
      await ref.read(purchaseDraftProvider.notifier).loadForEdit(detail);
      if (!mounted) return;
      _supplierInvController.text = detail.purchase.supplierInvoiceNo;
      _notesController.text = detail.purchase.notes;
      _itemSearchKey.currentState?.focus();
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(
          context,
          localizedMessage(AppLocalizations.of(context), e),
          isError: true,
        );
        context.go('/purchases');
      }
    } finally {
      if (mounted) setState(() => _loadingEdit = false);
    }
  }

  void _focusItemSearch() => _itemSearchKey.currentState?.focus();

  Future<void> _handleClear() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PurchaseDraftState draft = ref.read(purchaseDraftProvider);
    if (draft.lines.isNotEmpty) {
      final bool confirmed = await ConfirmDialog.show(
        context,
        title: l10n.purchasesClearTitle,
        message: l10n.purchasesClearConfirm,
      );
      if (!confirmed || !mounted) return;
    }
    await ref.read(purchaseDraftProvider.notifier).clear();
    if (!mounted) return;
    _supplierInvController.text = '';
    _notesController.text = '';
    if (widget.editPurchaseId != null) {
      context.go('/purchases/new');
    } else {
      _focusItemSearch();
    }
  }

  Future<bool> _confirmDuplicateIfNeeded(
    PurchaseDraftState draft,
    PartyRow supplier,
  ) async {
    final bool duplicate = await ref
        .read(purchaseServiceProvider)
        .supplierInvoiceExists(
          supplier.id,
          draft.supplierInvoiceNo,
          exceptId: draft.editingPurchaseId,
        );
    if (!mounted || !duplicate) return true;
    final AppLocalizations l10n = AppLocalizations.of(context);
    return ConfirmDialog.show(
      context,
      title: l10n.purchasesDuplicateSupplierInvTitle,
      message: l10n.purchasesDuplicateSupplierInvConfirm(
        draft.supplierInvoiceNo.trim(),
        supplier.name,
      ),
    );
  }

  Future<void> _handleSave({bool confirmClock = false}) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Role role = ref.read(sessionProvider)?.role ?? Role.user;
    final PurchaseDraftState draft = ref.read(purchaseDraftProvider);
    final PartyRow? supplier = draft.supplier;
    if (supplier == null) return;
    final bool wasEditing = draft.isEditing;
    try {
      if (!confirmClock &&
          role.can(Permission.viewPurchaseRegister) &&
          !await _confirmDuplicateIfNeeded(draft, supplier)) {
        return;
      }
      final PurchaseInvoiceRow saved = await ref
          .read(purchaseDraftProvider.notifier)
          .save(confirmClockWarning: confirmClock);
      if (!mounted) return;
      _supplierInvController.text = '';
      _notesController.text = '';
      showAppToast(context, l10n.salesSavedWithNo(saved.entryNo));
      if (wasEditing) {
        context.go('/purchases');
      } else {
        _focusItemSearch();
      }
    } on AppException catch (e) {
      if (!mounted) return;
      if (e.key == 'errClockWrong' && role.can(Permission.editCancelPurchase)) {
        final bool ok = await ConfirmDialog.show(
          context,
          title: l10n.salesClockWarningTitle,
          message: l10n.purchasesClockWarningConfirm,
        );
        if (ok && mounted) await _handleSave(confirmClock: true);
        return;
      }
      showAppToast(context, localizedMessage(l10n, e), isError: true);
    } catch (e, st) {
      AppLogger.error('purchases', 'Unexpected error saving purchase', e, st);
      if (mounted) showAppToast(context, l10n.errUnexpected, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PurchaseDraftState draft = ref.watch(purchaseDraftProvider);
    final Role role = ref.watch(sessionProvider)?.role ?? Role.user;
    final DateTime today = ref.watch(clockProvider)();
    final SalesUiSettings ui =
        ref.watch(salesUiSettingsProvider).value ?? SalesUiSettings.defaults;
    final Map<int, TaxRateRow> taxRates = ref.watch(taxRatesByIdProvider);
    final bool setupComplete = ref.watch(setupCompleteProvider).value ?? true;

    final bool canSave =
        setupComplete &&
        draft.supplier != null &&
        draft.supplierInvoiceNo.trim().isNotEmpty &&
        draft.lines.isNotEmpty &&
        draft.preview != null &&
        draft.previewError == null &&
        !draft.saving &&
        !_loadingEdit;
    final List<GridLine> gridLines = buildPurchaseGridLines(draft, taxRates);

    return PurchaseEntryShortcuts(
      canSave: canSave,
      onFocusSearch: _focusItemSearch,
      onSave: _handleSave,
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
                    l10n.purchasesEditingTitle(draft.editingEntryNo ?? ''),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              PurchaseEntryHeader(
                draft: draft,
                role: role,
                today: today,
                supplierInvController: _supplierInvController,
                onPartyPicked: _focusItemSearch,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loadingEdit
                    ? const Center(child: CircularProgressIndicator())
                    : PurchaseEntryWorkspace(
                        itemSearchKey: _itemSearchKey,
                        draft: draft,
                        gridLines: gridLines,
                        ui: ui,
                        canSave: canSave,
                        notesController: _notesController,
                        onRefocusSearch: _focusItemSearch,
                        onSave: _handleSave,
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
