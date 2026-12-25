import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../widgets/date_field.dart';

/// Filter controls bar for [PurchasesListScreen].
class PurchasesListFilterBar extends StatelessWidget {
  const PurchasesListFilterBar({
    required this.fromDate,
    required this.toDate,
    required this.minDate,
    required this.maxDate,
    required this.statusFilter,
    required this.searchController,
    required this.searchFocus,
    required this.onFromChanged,
    required this.onToChanged,
    required this.onStatusChanged,
    required this.onSearchChanged,
    super.key,
  });

  final DateTime fromDate;
  final DateTime toDate;
  final DateTime minDate;
  final DateTime maxDate;
  final String statusFilter;
  final TextEditingController searchController;
  final FocusNode searchFocus;
  final ValueChanged<DateTime> onFromChanged;
  final ValueChanged<DateTime> onToChanged;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onSearchChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Row(
      children: <Widget>[
        SizedBox(
          width: 175,
          child: DateField(
            label: l10n.salesFromDate,
            value: fromDate,
            firstDate: minDate,
            lastDate: maxDate,
            onChanged: onFromChanged,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 175,
          child: DateField(
            label: l10n.salesToDate,
            value: toDate,
            firstDate: minDate,
            lastDate: maxDate,
            onChanged: onToChanged,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 175,
          child: DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: statusFilter,
            decoration: InputDecoration(labelText: l10n.status),
            items: <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(
                value: '',
                child: Text(l10n.salesStatusAll),
              ),
              DropdownMenuItem<String>(
                value: 'active',
                child: Text(l10n.active),
              ),
              DropdownMenuItem<String>(
                value: 'cancelled',
                child: Text(l10n.salesStatusCancelled),
              ),
            ],
            onChanged: (String? val) => onStatusChanged(val ?? ''),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: searchController,
            focusNode: searchFocus,
            onChanged: (_) => onSearchChanged(),
            decoration: InputDecoration(
              hintText: l10n.purchasesListSearchHint,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
        ),
      ],
    );
  }
}

/// Summary footer showing purchase count, active total, and 200-row cap notice.
class PurchasesListFooter extends StatelessWidget {
  const PurchasesListFooter({
    required this.rowCount,
    required this.activeTotalPaise,
    super.key,
  });

  final int rowCount;
  final int activeTotalPaise;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Row(
      children: <Widget>[
        Text(l10n.purchasesListFooterCount('$rowCount')),
        const SizedBox(width: 24),
        Text(
          l10n.salesListActiveTotal('₹${formatRupees(activeTotalPaise)}'),
          style: AppTheme.amountTextStyle.copyWith(fontWeight: FontWeight.w600),
        ),
        if (rowCount >= 200) ...<Widget>[
          const SizedBox(width: 16),
          Text(
            l10n.salesListLatest200,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.warning),
          ),
        ],
      ],
    );
  }
}
