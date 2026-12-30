import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/qty.dart';
import '../../../data/database.dart';
import '../../../services/print_service.dart';
import '../../../services/sales_service.dart';
import '../../../services/tax_rate_service.dart';
import 'sales_print_actions.dart';

/// Action returned from [showInvoiceDetailDialog] when user clicks Edit or Cancel.
enum InvoiceDetailAction { none, edit, cancel }

/// Shows the read-only sales invoice detail dialog with tax breakdown and Print/Preview controls.
Future<InvoiceDetailAction> showInvoiceDetailDialog(
  BuildContext context, {
  required InvoiceDetail detail,
  required bool canEditCancel,
  required ValueChanged<PrintKind> onPrint,
  required ValueChanged<PrintKind> onPreview,
}) async {
  final InvoiceDetailAction? action = await showDialog<InvoiceDetailAction>(
    context: context,
    builder: (BuildContext dialogContext) => _InvoiceDetailDialog(
      detail: detail,
      canEditCancel: canEditCancel,
      onPrint: onPrint,
      onPreview: onPreview,
    ),
  );
  return action ?? InvoiceDetailAction.none;
}

class _InvoiceDetailDialog extends StatelessWidget {
  const _InvoiceDetailDialog({
    required this.detail,
    required this.canEditCancel,
    required this.onPrint,
    required this.onPreview,
  });

  final InvoiceDetail detail;
  final bool canEditCancel;
  final ValueChanged<PrintKind> onPrint;
  final ValueChanged<PrintKind> onPreview;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SalesInvoiceRow inv = detail.invoice;
    final bool isActive = inv.status == 'active';
    final TextStyle numStyle = AppTheme.amountTextStyle;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildHeader(context, l10n, inv, isActive),
              const SizedBox(height: 12),
              Expanded(child: _buildLinesTable(context, l10n, numStyle)),
              const SizedBox(height: 12),
              _buildTotalsFooter(context, l10n, inv, isActive),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AppLocalizations l10n,
    SalesInvoiceRow inv,
    bool isActive,
  ) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              '${l10n.salesDetailTitle}: ${inv.invoiceNo}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(width: 12),
            Chip(
              label: Text(
                isActive ? l10n.active : l10n.salesStatusCancelled,
                style: TextStyle(
                  color: isActive ? AppColors.success : colors.outline,
                ),
              ),
            ),
            const Spacer(),
            Text(
              displayDate(inv.invoiceDate),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 20,
          runSpacing: 4,
          children: <Widget>[
            Text('${l10n.salesCustomer}: ${detail.party.name}'),
            if (detail.party.gstin.isNotEmpty)
              Text('GSTIN: ${detail.party.gstin}'),
            Text('${l10n.salesPaymentMode}: ${inv.paymentMode.toUpperCase()}'),
            if (inv.notes.isNotEmpty) Text('${l10n.noteLabel}: ${inv.notes}'),
          ],
        ),
      ],
    );
  }

  Widget _buildLinesTable(
    BuildContext context,
    AppLocalizations l10n,
    TextStyle numStyle,
  ) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(6),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: 16,
            horizontalMargin: 12,
            columns: <DataColumn>[
              DataColumn(label: Text(l10n.salesGridItem)),
              DataColumn(label: Text(l10n.salesGridHsn)),
              DataColumn(label: Text(l10n.salesGridQty), numeric: true),
              DataColumn(label: Text(l10n.salesGridUnit)),
              DataColumn(label: Text(l10n.salesGridRate), numeric: true),
              DataColumn(label: Text(l10n.salesGridDiscount), numeric: true),
              DataColumn(label: Text(l10n.salesTaxableTotal), numeric: true),
              DataColumn(label: Text(l10n.salesGridTax), numeric: true),
              DataColumn(label: Text(l10n.salesCgst), numeric: true),
              DataColumn(label: Text(l10n.salesSgst), numeric: true),
              DataColumn(label: Text(l10n.salesIgst), numeric: true),
              DataColumn(label: Text(l10n.total), numeric: true),
            ],
            rows: detail.lines
                .map(
                  (SalesInvoiceItemRow l) => DataRow(
                    cells: <DataCell>[
                      DataCell(Text(l.itemName)),
                      DataCell(Text(l.hsn)),
                      DataCell(Text(formatQty(l.qtyMilli), style: numStyle)),
                      DataCell(Text(l.unit)),
                      DataCell(Text(formatRupees(l.rate), style: numStyle)),
                      DataCell(Text(formatRupees(l.discount), style: numStyle)),
                      DataCell(Text(formatRupees(l.taxable), style: numStyle)),
                      DataCell(
                        Text(
                          formatTaxPercent(l.taxPercentX100),
                          style: numStyle,
                        ),
                      ),
                      DataCell(Text(formatRupees(l.cgst), style: numStyle)),
                      DataCell(Text(formatRupees(l.sgst), style: numStyle)),
                      DataCell(Text(formatRupees(l.igst), style: numStyle)),
                      DataCell(
                        Text(formatRupees(l.lineTotal), style: numStyle),
                      ),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildTotalsFooter(
    BuildContext context,
    AppLocalizations l10n,
    SalesInvoiceRow inv,
    bool isActive,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Wrap(
            spacing: 16,
            runSpacing: 6,
            children: <Widget>[
              _TotalBadge(label: l10n.salesSubtotal, value: inv.subtotal),
              _TotalBadge(
                label: l10n.salesDiscountTotal,
                value: inv.discountTotal,
              ),
              _TotalBadge(
                label: l10n.salesTaxableTotal,
                value: inv.taxableTotal,
              ),
              if (inv.igstTotal > 0)
                _TotalBadge(label: l10n.salesIgst, value: inv.igstTotal)
              else ...<Widget>[
                _TotalBadge(label: l10n.salesCgst, value: inv.cgstTotal),
                _TotalBadge(label: l10n.salesSgst, value: inv.sgstTotal),
              ],
              _TotalBadge(label: l10n.salesRoundOff, value: inv.roundOff),
              _TotalBadge(
                label: l10n.salesGrandTotal,
                value: inv.grandTotal,
                bold: true,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (canEditCancel && isActive) ...<Widget>[
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(InvoiceDetailAction.edit),
            child: Text(l10n.edit),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () =>
                Navigator.of(context).pop(InvoiceDetailAction.cancel),
            child: Text(l10n.cancel),
          ),
        ],
        PrintKindMenuButton(
          label: l10n.printPreviewBtn,
          icon: Icons.visibility_outlined,
          onSelected: onPreview,
        ),
        const SizedBox(width: 8),
        PrintKindMenuButton(
          label: l10n.printPrintBtn,
          icon: Icons.print_outlined,
          onSelected: onPrint,
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(InvoiceDetailAction.none),
          child: Text(l10n.back),
        ),
      ],
    );
  }
}

class _TotalBadge extends StatelessWidget {
  const _TotalBadge({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final int value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(
          '₹${formatRupees(value)}',
          style: AppTheme.amountTextStyle.copyWith(
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
