/// P6 UI audit: names written into the receipt export zip, and the limits that
/// keep the archive whole.
library;

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/finance/receipts/receipts_model.dart';
import 'package:tf_domain/tf_domain.dart';

String _c(int rune) => String.fromCharCode(rune);

bool _hostile(int r) =>
    r < 0x20 ||
    (r >= 0x7f && r <= 0x9f) ||
    (r >= 0x200b && r <= 0x200f) ||
    (r >= 0x202a && r <= 0x202e) ||
    (r >= 0x2066 && r <= 0x2069) ||
    r == 0xfeff ||
    '\\/:*?"<>|'.contains(String.fromCharCode(r));

void main() {
  final day = LocalDate(2026, 11, 8);

  test('direction overrides and control marks never reach a file name', () {
    // A right-to-left override makes "invoice<RLO>gpj.exe" display reversed.
    final stem = exportStem(
      day,
      'invoice${_c(0x202e)}gpj.exe${_c(0x200b)}${_c(0x7f)}${_c(0x85)}',
    );
    expect(stem, '2026-11-08 invoice gpj.exe');
  });

  test('every random description gives a safe, bounded, unique-able name', () {
    final rnd = Random(60601);
    final pool = [
      '..',
      '/',
      r'\',
      ':',
      'CON',
      'nul',
      'a',
      ' ',
      '.',
      _c(0x202e),
      _c(0x2067),
      _c(0xfeff),
      _c(0),
      'é',
      'ا',
      '😀',
      '*',
      '?',
    ];
    for (var i = 0; i < 500; i++) {
      final text = [
        for (var k = 0; k < rnd.nextInt(120); k++)
          pool[rnd.nextInt(pool.length)]
      ].join();
      final stem = exportStem(day, text);
      expect(stem.startsWith('2026-11-08'), isTrue);
      expect(stem.runes.any(_hostile), isFalse, reason: 'for "$text"');
      expect(stem.runes.length, lessThanOrEqualTo(10 + 1 + 80));
      expect(stem.endsWith(' '), isFalse);
    }
  });

  test('a zip is limited by its entry count and by memory', () {
    expect(exportFits(count: 65535, totalBytes: 1), isTrue);
    expect(exportFits(count: 65536, totalBytes: 1), isFalse);
    expect(exportFits(count: 1, totalBytes: receiptExportMaxBytes), isTrue);
    expect(
        exportFits(count: 1, totalBytes: receiptExportMaxBytes + 1), isFalse);
  });
}
