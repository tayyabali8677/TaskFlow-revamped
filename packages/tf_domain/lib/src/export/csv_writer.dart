/// CSV, written and read (RFC 4180), as a pure function of the rows.
///
/// Two rules beyond the RFC, both about what a spreadsheet does with the file:
///
/// * **Formula injection guard.** A text cell that begins with `=`, `+`, `-`,
///   `@`, a tab or a carriage return is evaluated as a formula by Excel,
///   LibreOffice and Google Sheets. A task titled `=HYPERLINK(...)` would run
///   when the export is opened. Such a text cell is written with a leading
///   apostrophe (`'=1+1`), which every one of those programs shows as plain
///   text. Only [String] cells are guarded: a negative number is an `int` or
///   a `double`, written as is, so `-5` stays a number.
/// * **UTF-8 BOM option.** Excel on Windows opens a file without a byte order
///   mark in the legacy code page and shows mojibake for anything outside
///   ASCII. [CsvOptions.utf8Bom] adds the three bytes; leave it off for
///   tools that treat them as part of the first header.
library;

import 'dart:convert';
import 'dart:typed_data';

/// How a CSV file is written.
final class CsvOptions {
  const CsvOptions({
    this.utf8Bom = false,
    this.delimiter = ',',
    this.guardFormulas = true,
    this.lineBreak = '\r\n',
  }) : assert(delimiter.length == 1);

  final bool utf8Bom;
  final String delimiter;

  /// Prefix risky text cells with an apostrophe. Turn off only for a file
  /// that no spreadsheet will open.
  final bool guardFormulas;

  /// RFC 4180 says CRLF.
  final String lineBreak;
}

const List<int> _utf8Bom = [0xEF, 0xBB, 0xBF];

/// The characters that make a spreadsheet read a cell as a formula.
const String _formulaStarts = '=+-@\t\r';

/// One cell as it appears in the file, quoted when it must be.
///
/// null is an empty field and the empty string is `""`: both mean an empty
/// value, but only the second survives as a row of its own when it is the
/// only field.
String csvCell(Object? value, [CsvOptions options = const CsvOptions()]) {
  if (value == null || (value is double && !value.isFinite)) return '';
  var text = switch (value) {
    final String s => s,
    final bool b => b ? 'true' : 'false',
    final int i => i.toString(),
    final double d => d.toString(),
    final DateTime t => t.toUtc().toIso8601String(),
    _ => value.toString(),
  };
  if (value is String &&
      options.guardFormulas &&
      text.isNotEmpty &&
      _formulaStarts.contains(text[0])) {
    text = "'$text";
  }
  if (text.isEmpty) return '""';
  final needsQuotes =
      text.contains(options.delimiter) ||
      text.contains('"') ||
      text.contains('\n') ||
      text.contains('\r') ||
      text.startsWith(' ') ||
      text.endsWith(' ');
  return needsQuotes ? '"${text.replaceAll('"', '""')}"' : text;
}

/// [rows] as CSV text. Every row is terminated by a line break, the last one
/// too. The BOM is not part of the text; see [encodeCsvBytes].
String encodeCsv(
  Iterable<Iterable<Object?>> rows, [
  CsvOptions options = const CsvOptions(),
]) {
  final out = StringBuffer();
  for (final row in rows) {
    final cells = [for (final cell in row) csvCell(cell, options)];
    // A line holding one empty field would be a blank line, which readers
    // skip; quoting it keeps the row.
    if (cells.length == 1 && cells.single.isEmpty) cells[0] = '""';
    out
      ..write(cells.join(options.delimiter))
      ..write(options.lineBreak);
  }
  return out.toString();
}

/// [encodeCsv] as UTF-8 bytes, with the BOM when [CsvOptions.utf8Bom].
Uint8List encodeCsvBytes(
  Iterable<Iterable<Object?>> rows, [
  CsvOptions options = const CsvOptions(),
]) {
  final body = utf8.encode(encodeCsv(rows, options));
  if (!options.utf8Bom) return Uint8List.fromList(body);
  return Uint8List.fromList([..._utf8Bom, ...body]);
}

/// Reads CSV text back into rows of strings. A BOM is skipped. For tests and
/// for reading what [encodeCsv] wrote: it does not undo the formula guard.
///
/// An unquoted empty field and a quoted empty field both read as `''`.
List<List<String>> decodeCsv(String text, {String delimiter = ','}) {
  var s = text;
  if (s.startsWith('﻿')) s = s.substring(1);
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var inQuotes = false;
  var pending = false; // a cell has begun on this row
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < s.length && s[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        cell.write(ch);
      }
      continue;
    }
    if (ch == '"') {
      inQuotes = true;
      pending = true;
    } else if (ch == delimiter) {
      row.add(cell.toString());
      cell.clear();
      pending = true;
    } else if (ch == '\r' || ch == '\n') {
      if (ch == '\r' && i + 1 < s.length && s[i + 1] == '\n') i++;
      if (pending || cell.isNotEmpty || row.isNotEmpty) {
        row.add(cell.toString());
        rows.add(row);
      }
      row = <String>[];
      cell.clear();
      pending = false;
    } else {
      cell.write(ch);
      pending = true;
    }
  }
  if (pending || cell.isNotEmpty || row.isNotEmpty) {
    row.add(cell.toString());
    rows.add(row);
  }
  return rows;
}
