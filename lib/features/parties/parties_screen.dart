import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/india/states.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/logging/app_logger.dart';
import '../../core/session/permission.dart';
import '../../core/session/role.dart';
import '../../core/session/session_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../data/database.dart';
import '../../services/party_service.dart';
import 'widgets/party_form_dialog.dart';

/// Customers and Suppliers screen with search, status toggle, duplicate-phone guard, and role limits.
class PartiesScreen extends ConsumerStatefulWidget {
  const PartiesScreen({super.key});

  @override
  ConsumerState<PartiesScreen> createState() => _PartiesScreenState();
}

class _PartiesScreenState extends ConsumerState<PartiesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  bool _showInactive = false;
  bool _loading = true;
  String? _errorText;
  List<PartyRow> _parties = <PartyRow>[];

  String get _activeTabType =>
      _tabController.index == 0 ? 'customer' : 'supplier';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _load();
      }
    });
    Future<void>.microtask(_load);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorText = null;
    });
    try {
      final List<PartyRow> rows = await ref
          .read(partyServiceProvider)
          .search(
            _searchController.text,
            type: _activeTabType,
            activeOnly: !_showInactive,
          );
      if (!mounted) {
        return;
      }
      setState(() => _parties = rows);
    } on AppException catch (e) {
      if (mounted) {
        setState(
          () => _errorText = localizedMessage(AppLocalizations.of(context), e),
        );
      }
    } catch (e, st) {
      AppLogger.error('parties', 'Failed loading parties', e, st);
      if (mounted) {
        setState(() => _errorText = AppLocalizations.of(context).errUnexpected);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _onAddOrEdit({PartyRow? existing}) async {
    final PartyRow? saved = await showPartyFormDialog(
      context,
      ref,
      existing: existing,
      defaultType: _activeTabType,
    );
    if (saved == null || !mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).infoSaved)),
      );
    await _load();
  }

  Future<void> _onToggleActive(PartyRow party) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(partyServiceProvider)
          .setActive(party.id, party.isActive != 1);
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
    final bool canAdd = role.can(Permission.addParty);
    final bool canEdit = role.can(Permission.editParties);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  l10n.parties,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: (_) => _load(),
                    decoration: InputDecoration(
                      hintText: l10n.searchPartiesHint,
                      prefixIcon: const Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilterChip(
                  label: Text(l10n.showInactive),
                  selected: _showInactive,
                  onSelected: (bool v) {
                    _showInactive = v;
                    _load();
                  },
                ),
                if (canAdd) ...<Widget>[
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: () => _onAddOrEdit(),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(l10n.addParty),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            TabBar(
              controller: _tabController,
              tabs: <Tab>[
                Tab(text: l10n.customersTab),
                Tab(text: l10n.suppliersTab),
              ],
            ),
            const Divider(height: 1, thickness: 1),
            const SizedBox(height: 12),
            Expanded(child: _buildTable(l10n, colors, canEdit)),
          ],
        ),
      ),
    );
  }

  Widget _buildTable(AppLocalizations l10n, ColorScheme colors, bool canEdit) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorText != null) {
      return Center(
        child: Text(_errorText!, style: TextStyle(color: colors.error)),
      );
    }
    if (_parties.isEmpty) {
      return Center(child: Text(l10n.noPartiesFound));
    }

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 20,
          horizontalMargin: 12,
          columns: <DataColumn>[
            DataColumn(label: Text(l10n.name)),
            DataColumn(label: Text(l10n.phone)),
            DataColumn(label: Text(l10n.stateLabel)),
            DataColumn(label: Text(l10n.gstin)),
            DataColumn(label: Text(l10n.status)),
            if (canEdit) DataColumn(label: Text(l10n.actions)),
          ],
          rows: _parties.map((PartyRow p) {
            final bool active = p.isActive == 1;
            final String stateLabel = kIndianStates[p.stateCode] ?? '';
            return DataRow(
              cells: <DataCell>[
                DataCell(Text(p.name)),
                DataCell(Text(p.phone)),
                DataCell(Text(stateLabel)),
                DataCell(Text(p.gstin)),
                DataCell(
                  Text(
                    active ? l10n.active : l10n.inactive,
                    style: TextStyle(
                      color: active ? AppColors.success : colors.outline,
                    ),
                  ),
                ),
                if (canEdit)
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        TextButton(
                          onPressed: () => _onAddOrEdit(existing: p),
                          child: Text(l10n.edit),
                        ),
                        if (p.isWalkin != 1)
                          TextButton(
                            onPressed: () => _onToggleActive(p),
                            child: Text(
                              active ? l10n.disableUser : l10n.enableUser,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}
