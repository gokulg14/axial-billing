import 'dart:convert';
import 'dart:typed_data';

/// Writes RFC-4180 CSV with UTF-8 BOM and CRLF line endings for Excel support.
class CsvWriter {
  const CsvWriter();

  /// Escapes a single CSV [value] using double quotes when needed.
  static String escapeField(String value) {
    final bool needsQuotes =
        value.contains(',') ||
        value.contains('"') ||
        value.contains('\r') ||
        value.contains('\n');
    if (!needsQuotes) {
      return value;
    }
    return '"${value.replaceAll('"', '""')}"';
  }

  /// Builds CSV text starting with a UTF-8 BOM (`\uFEFF`) and CRLF rows.
  String build(List<List<String>> rows) {
    final StringBuffer buffer = StringBuffer('\uFEFF');
    for (final List<String> row in rows) {
      buffer.write(row.map(escapeField).join(','));
      buffer.write('\r\n');
    }
    return buffer.toString();
  }

  /// Encodes [rows] as UTF-8 bytes starting with `EF BB BF`.
  Uint8List toBytes(List<List<String>> rows) =>
      Uint8List.fromList(utf8.encode(build(rows)));
}
