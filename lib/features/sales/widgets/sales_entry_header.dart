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
import '../providers/sales_draft_notifier.dart';

/// Top header bar for [SalesEntryScreen]: invoice number, date picker, and customer selector.
class SalesEntryHeader extends ConsumerWidget {
  const SalesEntryHeader({
    required this.draft,
    required this.role,
    required this.today,
    required this.onPartyPicked,
    super.key,
  });

  final SalesDraftState draft;
  final Role role;
  final DateTime today;
  final VoidCallback onPartyPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DateTime cleanToday = DateTime(today.year, today.month, today.day);

    final bool canEditDate = role.can(Permission.editCancelSale);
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

    final PartyRow? selectedParty = draft.party;
    final String stateName = selectedParty != null
        ? (kIndianStates[selectedParty.stateCode] ?? '')
        : '';

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: 170,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: l10n.salesInvoiceNumber,
                  isDense: true,
                ),
                child: Text(
                  draft.numberPreview ?? '—',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 165,
              child: DateField(
                label: l10n.date,
                value: draft.date,
                firstDate: firstDate,
                lastDate: lastDate,
                enabled: canEditDate,
                onChanged: (DateTime d) {
                  ref.read(salesDraftProvider.notifier).setDate(d);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: SearchField<PartyRow>(
                hint: l10n.salesSearchCustomerHint,
                search: (String q) =>
                    ref.read(partyServiceProvider).search(q, type: 'customer'),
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
                  ref.read(salesDraftProvider.notifier).setParty(party);
                  onPartyPicked();
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: l10n.salesAddCustomerTooltip,
              icon: const Icon(Icons.person_add_alt_1),
              onPressed: () async {
                final PartyRow? created = await showPartyFormDialog(
                  context,
                  ref,
                  defaultType: 'customer',
                );
                if (created != null && context.mounted) {
                  ref.read(salesDraftProvider.notifier).setParty(created);
                  onPartyPicked();
                }
              },
            ),
            const SizedBox(width: 12),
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
                child: selectedParty == null
                    ? Text(l10n.salesCustomer)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            selectedParty.name,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (selectedParty.phone.isNotEmpty ||
                              stateName.isNotEmpty ||
                              selectedParty.gstin.isNotEmpty)
                            Text(
                              <String>[
                                if (selectedParty.phone.isNotEmpty)
                                  selectedParty.phone,
                                if (stateName.isNotEmpty)
                                  '${selectedParty.stateCode} $stateName',
                                if (selectedParty.gstin.isNotEmpty)
                                  selectedParty.gstin,
                              ].join(' • '),
                              style: Theme.of(context).textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
