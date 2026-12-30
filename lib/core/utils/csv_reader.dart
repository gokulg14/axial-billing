import 'dart:convert';
import 'dart:typed_data';

/// Parses RFC-4180 CSV text, supporting UTF-8 BOM, quoted fields, doubled quotes, and embedded newlines.
class CsvReader {
  const CsvReader();

  /// Decodes UTF-8 [bytes] (stripping optional BOM) and parses all CSV rows.
  List<List<String>> parseBytes(Uint8List bytes) {
    return parse(utf8.decode(bytes));
  }

  /// Parses CSV [input], stripping a leading UTF-8 BOM (`\uFEFF`) if present.
  List<List<String>> parse(String input) {
    final String text = input.startsWith('\uFEFF') ? input.substring(1) : input;
    if (text.isEmpty) {
      return <List<String>>[];
    }

    final List<List<String>> rows = <List<String>>[];
    List<String> currentRow = <String>[];
    final StringBuffer field = StringBuffer();
    bool inQuotes = false;
    bool justClosedQuote = false;
    bool hasFieldContent = false;

    for (int i = 0; i < text.length; i++) {
      final String ch = text[i];

      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
            justClosedQuote = true;
          }
        } else {
          field.write(ch);
        }
        continue;
      }

      if (ch == '"' && !hasFieldContent && !justClosedQuote) {
        inQuotes = true;
        hasFieldContent = true;
      } else if (ch == ',') {
        currentRow.add(field.toString());
        field.clear();
        hasFieldContent = false;
        justClosedQuote = false;
      } else if (ch == '\r' || ch == '\n') {
        if (ch == '\r' && i + 1 < text.length && text[i + 1] == '\n') {
          i++;
        }
        currentRow.add(field.toString());
        rows.add(currentRow);
        currentRow = <String>[];
        field.clear();
        hasFieldContent = false;
        justClosedQuote = false;
      } else {
        field.write(ch);
        hasFieldContent = true;
      }
    }

    if (inQuotes) {
      throw const FormatException('Unterminated quoted field in CSV.');
    }

    if (hasFieldContent || justClosedQuote || currentRow.isNotEmpty) {
      currentRow.add(field.toString());
      rows.add(currentRow);
    }

    return rows;
  }
}
