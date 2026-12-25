import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/india/states.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/session/permission.dart';
import '../../../core/session/role.dart';
import '../../../core/utils/dates.dart';
import '../../../data/database.dart';
import '../../../services/party_service.dart';
import '../../../widgets/date_field.dart';
import '../../../widgets/search_field.dart';
import '../../parties/widgets/party_form_dialog.dart';
import '../providers/purchase_draft_notifier.dart';

/// Top header bar for [PurchaseEntryScreen]: entry no, date, supplier selector, and supplier invoice no.
class PurchaseEntryHeader extends ConsumerWidget {
  const PurchaseEntryHeader({
    required this.draft,
    required this.role,
    required this.today,
    required this.supplierInvController,
    required this.onPartyPicked,
    super.key,
  });

  final PurchaseDraftState draft;
  final Role role;
  final DateTime today;
  final TextEditingController supplierInvController;
  final VoidCallback onPartyPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DateTime cleanToday = DateTime(today.year, today.month, today.day);

    final bool canEditDate = role.can(Permission.editCancelPurchase);
    late final DateTime firstDate;
    late final DateTime lastDate;
    if (!canEditDate) {
      firstDate = cleanToday;
      lastDate = cleanToday;
    } else if (draft.isEditing) {
      final ({DateTime start, DateTime end}) fy = financialYearBounds(
        draft.date,
      );
      firstDate = fy.start;
      lastDate = fy.end.isBefore(cleanToday) ? fy.end : cleanToday;
    } else {
      firstDate = previousFinancialYearStart(cleanToday);
      lastDate = cleanToday;
    }

    final PartyRow? selectedSupplier = draft.supplier;
    final String stateName = selectedSupplier != null
        ? (kIndianStates[selectedSupplier.stateCode] ?? '')
        : '';

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: 165,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: l10n.purchasesEntryNoLabel,
                  isDense: true,
                ),
                child: Text(
                  draft.entryNoPreview ?? '—',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 155,
              child: DateField(
                label: l10n.date,
                value: draft.date,
                firstDate: firstDate,
                lastDate: lastDate,
                enabled: canEditDate,
                onChanged: (DateTime d) {
                  ref.read(purchaseDraftProvider.notifier).setDate(d);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: SearchField<PartyRow>(
                hint: l10n.purchasesSupplierHint,
                search: (String q) =>
                    ref.read(partyServiceProvider).search(q, type: 'supplier'),
                itemBuilder: (BuildContext context, PartyRow party) => ListTile(
                  dense: true,
                  title: Text(party.name),
                  subtitle: party.phone.isNotEmpty || party.gstin.isNotEmpty
                      ? Text(
                          <String>[
                            if (party.phone.isNotEmpty) party.phone,
                            if (party.gstin.isNotEmpty) party.gstin,
                          ].join(' • '),
                        )
                      : null,
                ),
                onSelected: (PartyRow party) {
                  ref.read(purchaseDraftProvider.notifier).setSupplier(party);
                  onPartyPicked();
                },
              ),
            ),
            const SizedBox(width: 6),
            IconButton.filledTonal(
              tooltip: l10n.purchasesAddSupplier,
              icon: const Icon(Icons.person_add_alt_1),
              onPressed: () async {
                final PartyRow? created = await showPartyFormDialog(
                  context,
                  ref,
                  initialType: 'supplier',
                );
                if (created != null && context.mounted) {
                  ref.read(purchaseDraftProvider.notifier).setSupplier(created);
                  onPartyPicked();
                }
              },
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: selectedSupplier == null
                    ? Text(
                        l10n.purchasesSupplierLabel,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            selectedSupplier.name,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (selectedSupplier.phone.isNotEmpty ||
                              selectedSupplier.gstin.isNotEmpty)
                            Text(
                              <String>[
                                if (selectedSupplier.phone.isNotEmpty)
                                  selectedSupplier.phone,
                                if (selectedSupplier.gstin.isNotEmpty)
                                  selectedSupplier.gstin,
                              ].join(' • '),
                              style: Theme.of(context).textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (stateName.isNotEmpty)
                            Text(
                              l10n.salesStateBadge(stateName),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: colors.primary),
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 185,
              child: TextField(
                controller: supplierInvController,
                maxLength: 30,
                onChanged: (String v) => ref
                    .read(purchaseDraftProvider.notifier)
                    .setSupplierInvoiceNo(v),
                decoration: InputDecoration(
                  labelText: l10n.purchasesSupplierInvNoLabel,
                  hintText: l10n.purchasesSupplierInvNoHint,
                  counterText: '',
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
