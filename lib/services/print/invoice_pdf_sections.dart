import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/pdf/print_strings.dart';
import '../../core/utils/money.dart';
import 'invoice_layout.dart';

/// Attempts to decode [bytes] as a PDF raster image; returns `null` if invalid or empty.
pw.ImageProvider? tryDecodeInvoiceLogo(Uint8List? bytes) {
  if (bytes == null || bytes.isEmpty || bytes.length > 1024 * 1024) {
    return null;
  }
  try {
    return pw.MemoryImage(bytes);
  } catch (_) {
    return null;
  }
}

/// Top company branding and `TAX INVOICE` / `INVOICE` header block.
pw.Widget buildInvoiceHeader(InvoiceLayout layout, pw.ImageProvider? logo) {
  final PrintStrings s = layout.strings;
  return pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 10),
    padding: const pw.EdgeInsets.only(bottom: 8),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey500)),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: <pw.Widget>[
        pw.Expanded(
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              if (logo != null) ...<pw.Widget>[
                pw.Image(logo, width: 48, height: 48, fit: pw.BoxFit.contain),
                pw.SizedBox(width: 10),
              ],
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: <pw.Widget>[
                    pw.Text(
                      layout.companyName,
                      style: const pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (layout.companyAddress.isNotEmpty)
                      pw.Text(
                        layout.companyAddress,
                        style: const pw.TextStyle(fontSize: 8.5),
                      ),
                    if (layout.companyPhone.isNotEmpty)
                      pw.Text(
                        '${s['phone']}: ${layout.companyPhone}',
                        style: const pw.TextStyle(fontSize: 8.5),
                      ),
                    if (layout.companyEmail.isNotEmpty)
                      pw.Text(
                        layout.companyEmail,
                        style: const pw.TextStyle(fontSize: 8.5),
                      ),
                    if (layout.hasGstin)
                      pw.Text(
                        '${s['gstin']}: ${layout.companyGstin}',
                        style: const pw.TextStyle(fontSize: 8.5),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Text(
          layout.title,
          style: const pw.TextStyle(
            fontSize: 15,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    ),
  );
}

/// Invoice metadata (number, date, payment mode, place of supply) and Bill To block.
pw.Widget buildInvoiceMetaAndBillTo(InvoiceLayout layout) {
  final PrintStrings s = layout.strings;
  final InvoiceCustomerLayout c = layout.customer;
  return pw.Container(
    padding: const pw.EdgeInsets.all(8),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Text(
                s['billTo'],
                style: const pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                c.name,
                style: const pw.TextStyle(
                  fontSize: 9.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (c.address.isNotEmpty)
                pw.Text(c.address, style: const pw.TextStyle(fontSize: 8.5)),
              if (c.phone.isNotEmpty)
                pw.Text(
                  '${s['phone']}: ${c.phone}',
                  style: const pw.TextStyle(fontSize: 8.5),
                ),
              if (c.gstin.isNotEmpty)
                pw.Text(
                  '${s['gstin']}: ${c.gstin}',
                  style: const pw.TextStyle(fontSize: 8.5),
                ),
              if (c.state.isNotEmpty)
                pw.Text(c.state, style: const pw.TextStyle(fontSize: 8.5)),
            ],
          ),
        ),
        pw.SizedBox(width: 16),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: <pw.Widget>[
              _metaLine(s['invoiceNo'], layout.invoiceNo),
              _metaLine(s['date'], layout.dateDisplay),
              _metaLine(s['paymentMode'], layout.paymentMode),
              if (layout.placeOfSupply.isNotEmpty)
                _metaLine(s['placeOfSupply'], layout.placeOfSupply),
            ],
          ),
        ),
      ],
    ),
  );
}

pw.Widget _metaLine(String label, String value) => pw.Padding(
  padding: const pw.EdgeInsets.only(bottom: 2),
  child: pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.end,
    children: <pw.Widget>[
      pw.Text(
        '$label: ',
        style: const pw.TextStyle(
          fontSize: 8.5,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
      pw.Text(value, style: const pw.TextStyle(fontSize: 8.5)),
    ],
  ),
);

/// Tax slab breakdown table placed below the items table.
pw.Widget buildInvoiceTaxSummaryTable(InvoiceLayout layout) {
  final PrintStrings s = layout.strings;
  final bool interState = layout.totals.isInterState;
  const pw.TextStyle headStyle = pw.TextStyle(
    fontSize: 8,
    fontWeight: pw.FontWeight.bold,
  );
  const pw.TextStyle cellStyle = pw.TextStyle(fontSize: 8);
  const pw.EdgeInsets pad = pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3);

  final List<(String label, pw.TextAlign align)> headers =
      <(String, pw.TextAlign)>[
        (s['taxPercent'], pw.TextAlign.right),
        (s['taxableValue'], pw.TextAlign.right),
        if (interState)
          (s['igst'], pw.TextAlign.right)
        else ...<(String, pw.TextAlign)>[
          (s['cgst'], pw.TextAlign.right),
          (s['sgst'], pw.TextAlign.right),
        ],
      ];

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: <pw.Widget>[
      pw.Text(
        s['taxSummary'],
        style: const pw.TextStyle(
          fontSize: 8.5,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
      pw.SizedBox(height: 4),
      pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
        defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
        children: <pw.TableRow>[
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey200),
            children: <pw.Widget>[
              for (final (String h, pw.TextAlign align) in headers)
                pw.Padding(
                  padding: pad,
                  child: pw.Text(h, style: headStyle, textAlign: align),
                ),
            ],
          ),
          for (final InvoiceTaxSummaryRow row in layout.taxSummary)
            pw.TableRow(
              children: <pw.Widget>[
                pw.Padding(
                  padding: pad,
                  child: pw.Text(
                    row.taxPercentText,
                    style: cellStyle,
                    textAlign: pw.TextAlign.right,
                  ),
                ),
                pw.Padding(
                  padding: pad,
                  child: pw.Text(
                    formatRupees(row.taxable),
                    style: cellStyle,
                    textAlign: pw.TextAlign.right,
                  ),
                ),
                if (interState)
                  pw.Padding(
                    padding: pad,
                    child: pw.Text(
                      formatRupees(row.igst),
                      style: cellStyle,
                      textAlign: pw.TextAlign.right,
                    ),
                  )
                else ...<pw.Widget>[
                  pw.Padding(
                    padding: pad,
                    child: pw.Text(
                      formatRupees(row.cgst),
                      style: cellStyle,
                      textAlign: pw.TextAlign.right,
                    ),
                  ),
                  pw.Padding(
                    padding: pad,
                    child: pw.Text(
                      formatRupees(row.sgst),
                      style: cellStyle,
                      textAlign: pw.TextAlign.right,
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    ],
  );
}
