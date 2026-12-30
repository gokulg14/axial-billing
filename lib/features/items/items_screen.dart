import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/logging/app_logger.dart';
import '../../core/session/permission.dart';
import '../../core/session/role.dart';
import '../../core/session/session_provider.dart';
import '../../data/database.dart';
import '../../services/item_service.dart';
import '../../services/tax_rate_service.dart';
import '../printing/label_print_dialog.dart';
import 'widgets/adjust_stock_dialog.dart';
import 'widgets/item_form_dialog.dart';
import 'widgets/items_table.dart';
import 'widgets/stock_history_dialog.dart';

/// Inventory items screen with search, low-stock/inactive toggles, stock adjustment, and role filtering.
class ItemsScreen extends ConsumerStatefulWidget {
  const ItemsScreen({super.key});

  @override
  ConsumerState<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends ConsumerState<ItemsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  bool _lowStockOnly = false;
  bool _showInactive = false;
  bool _loading = true;
  String? _errorText;
  List<ItemRow> _items = <ItemRow>[];
  Map<int, TaxRateRow> _taxRates = const <int, TaxRateRow>{};
  final Set<int> _selectedIds = <int>{};

  @override
  void initState() {
    super.initState();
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
      final ItemService itemService = ref.read(itemServiceProvider);
      final List<TaxRateRow> rates = await ref
          .read(taxRateServiceProvider)
          .list(activeOnly: false);
      final String query = _searchController.text.trim();
      final List<ItemRow> items;
      if (_lowStockOnly) {
        final List<ItemRow> low = await itemService.lowStock();
        if (query.isEmpty) {
          items = low;
        } else {
          final String lower = query.toLowerCase();
          items = low
              .where(
                (ItemRow i) =>
                    i.name.toLowerCase().contains(lower) ||
                    (i.code?.toLowerCase().startsWith(lower) ?? false) ||
                    i.barcode == query,
              )
              .toList();
        }
      } else {
        items = await itemService.search(query, activeOnly: !_showInactive);
      }

      if (!mounted) {
        return;
      }
      setState(() {
        _taxRates = <int, TaxRateRow>{
          for (final TaxRateRow r in rates) r.id: r,
        };
        _items = items;
        final Set<int> visibleIds = items.map((ItemRow i) => i.id).toSet();
        _selectedIds.removeWhere((int id) => !visibleIds.contains(id));
      });
    } on AppException catch (e) {
      if (mounted) {
        setState(
          () => _errorText = localizedMessage(AppLocalizations.of(context), e),
        );
      }
    } catch (e, st) {
      AppLogger.error('items', 'Failed loading items list', e, st);
      if (mounted) {
        setState(() => _errorText = AppLocalizations.of(context).errUnexpected);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _onAddOrEdit({ItemRow? existing}) async {
    final bool saved = await showItemFormDialog(
      context,
      ref,
      existing: existing,
    );
    if (!saved || !mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).infoSaved)),
      );
    await _load();
  }

  Future<void> _onAdjustStock(ItemRow item) async {
    final bool adjusted = await showAdjustStockDialog(context, ref, item);
    if (!adjusted || !mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).infoSaved)),
      );
    await _load();
  }

  Future<void> _onPrintLabels() async {
    final List<ItemRow> selected = _items
        .where((ItemRow i) => _selectedIds.contains(i.id))
        .toList();
    if (selected.isEmpty) return;
    await LabelPrintDialog.show(context, items: selected);
  }

  Future<void> _onToggleActive(ItemRow item) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(itemServiceProvider)
          .setActive(item.id, item.isActive != 1);
      if (!mounted) {
        return;
      }
      await _load();
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(localizedMessage(l10n, e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Role role = ref.watch(sessionProvider)?.role ?? Role.user;
    final bool canEdit = role.can(Permission.editItems);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(l10n.items, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(width: 24),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocus,
                    autofocus: true,
                    onChanged: (_) => _load(),
                    decoration: InputDecoration(
                      hintText: l10n.searchItemsHint,
                      prefixIcon: const Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                FilterChip(
                  label: Text(l10n.lowStockOnly),
                  selected: _lowStockOnly,
                  onSelected: (bool v) {
                    _lowStockOnly = v;
                    _load();
                  },
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(l10n.showInactive),
                  selected: _showInactive,
                  onSelected: _lowStockOnly
                      ? null
                      : (bool v) {
                          _showInactive = v;
                          _load();
                        },
                ),
                if (canEdit) ...<Widget>[
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: _selectedIds.isNotEmpty ? _onPrintLabels : null,
                    icon: const Icon(Icons.qr_code_2_outlined, size: 18),
                    label: Text(l10n.labelsPrintBtn),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () => _onAddOrEdit(),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(l10n.addItem),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorText != null
                  ? Center(
                      child: Text(
                        _errorText!,
                        style: TextStyle(color: colors.error),
                      ),
                    )
                  : _items.isEmpty
                  ? Center(child: Text(l10n.noItemsFound))
                  : ItemsTable(
                      items: _items,
                      taxRates: _taxRates,
                      canEdit: canEdit,
                      selectedIds: _selectedIds,
                      onToggleSelectAll: (bool selected) {
                        setState(() {
                          if (selected) {
                            _selectedIds.addAll(
                              _items.map((ItemRow i) => i.id),
                            );
                          } else {
                            _selectedIds.clear();
                          }
                        });
                      },
                      onToggleRow: (int itemId, bool selected) {
                        setState(() {
                          if (selected) {
                            _selectedIds.add(itemId);
                          } else {
                            _selectedIds.remove(itemId);
                          }
                        });
                      },
                      onEdit: (ItemRow item) => _onAddOrEdit(existing: item),
                      onAdjustStock: _onAdjustStock,
                      onStockHistory: (ItemRow item) =>
                          showStockHistoryDialog(context, ref, item),
                      onToggleActive: _onToggleActive,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
