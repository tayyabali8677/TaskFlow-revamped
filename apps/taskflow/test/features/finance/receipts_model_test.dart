/// The receipt vault's plain logic: file types, sizes written with integer
/// arithmetic, export names, and the zip writer checked by reading the archive
/// back (central directory, checksums, UTF-8 names).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/finance/receipts/receipt_zip.dart';
import 'package:taskflow/src/features/finance/receipts/receipts_model.dart';
import 'package:tf_domain/tf_domain.dart';

/// A reader of what [writeZip] writes: enough to prove the archive is whole.
List<({String name, Uint8List bytes, int crc})> readZip(Uint8List zip) {
  final data = ByteData.sublistView(zip);
  // The end record is the last 22 bytes (no comment).
  final end = zip.length - 22;
  expect(data.getUint32(end, Endian.little), 0x06054b50);
  final count = data.getUint16(end + 10, Endian.little);
  var at = data.getUint32(end + 16, Endian.little);
  final out = <({String name, Uint8List bytes, int crc})>[];
  for (var i = 0; i < count; i++) {
    expect(data.getUint32(at, Endian.little), 0x02014b50);
    final crc = data.getUint32(at + 16, Endian.little);
    final size = data.getUint32(at + 24, Endian.little);
    final nameLen = data.getUint16(at + 28, Endian.little);
    final localAt = data.getUint32(at + 42, Endian.little);
    final name = utf8.decode(zip.sublist(at + 46, at + 46 + nameLen));
    // The local header repeats the name; the data follows it.
    expect(data.getUint32(localAt, Endian.little), 0x04034b50);
    final localName = data.getUint16(localAt + 26, Endian.little);
    final start = localAt + 30 + localName;
    out.add((
      name: name,
      bytes: Uint8List.sublistView(zip, start, start + size),
      crc: crc,
    ));
    at += 46 + nameLen;
  }
  return out;
}

void main() {
  group('file types', () {
    test('photos and PDFs are receipts, anything else is not', () {
      expect(receiptMimeOf('a.JPG'), 'image/jpeg');
      expect(receiptMimeOf('a.jpeg'), 'image/jpeg');
      expect(receiptMimeOf('scan.png'), 'image/png');
      expect(receiptMimeOf('x.heic'), 'image/heic');
      expect(receiptMimeOf('bill.pdf'), 'application/pdf');
      expect(receiptMimeOf('notes.txt'), isNull);
      expect(receiptMimeOf('noextension'), isNull);
    });

    test('only formats Flutter can draw are previewed', () {
      expect(canPreview('image/png'), isTrue);
      expect(canPreview('image/heic'), isFalse);
      expect(canPreview('application/pdf'), isFalse);
    });
  });

  group('sizeText', () {
    test('bytes, then one decimal, truncated and never rounded up', () {
      expect(sizeText(0), (value: '0', unit: SizeUnit.bytes));
      expect(sizeText(1023), (value: '1023', unit: SizeUnit.bytes));
      expect(sizeText(1024), (value: '1', unit: SizeUnit.kilobytes));
      expect(sizeText(1536), (value: '1.5', unit: SizeUnit.kilobytes));
      // 1.99 MB is shown as 1.9, not 2.
      expect(sizeText(2087000), (value: '1.9', unit: SizeUnit.megabytes));
      expect(
          sizeText(10 * 1024 * 1024), (value: '10', unit: SizeUnit.megabytes));
      expect(sizeText(3 * 1024 * 1024 * 1024),
          (value: '3', unit: SizeUnit.gigabytes));
    });
  });

  group('export names', () {
    test('a date and a description, with path characters removed', () {
      expect(exportStem(LocalDate(2026, 11, 1), 'Lunch with Ali'),
          '2026-11-01 Lunch with Ali');
      expect(exportStem(LocalDate(2026, 3, 9), r'a/b\c:d*e?f"g<h>i|j'),
          '2026-03-09 a b c d e f g h i j');
      expect(exportStem(LocalDate(2026, 3, 9), null), '2026-03-09');
      expect(exportStem(LocalDate(2026, 3, 9), '   '), '2026-03-09');
      expect(exportStem(LocalDate(2026, 3, 9), 'x' * 200).length,
          '2026-03-09 '.length + 80);
    });

    test('repeats are numbered before the extension, ignoring case', () {
      expect(
        uniqueNames(['a.jpg', 'a.jpg', 'B.png', 'b.png', 'a.jpg']),
        ['a.jpg', 'a (2).jpg', 'B.png', 'b (2).png', 'a (3).jpg'],
      );
    });

    test('a numbered name that already exists is skipped', () {
      expect(
        uniqueNames(['a (2).jpg', 'a.jpg', 'a.jpg']),
        ['a (2).jpg', 'a.jpg', 'a (3).jpg'],
      );
    });
  });

  group('the filter', () {
    test('is active when anything narrows it', () {
      expect(const ReceiptFilter().isActive, isFalse);
      expect(const ReceiptFilter(text: '  ').isActive, isFalse);
      expect(const ReceiptFilter(text: 'x').isActive, isTrue);
      expect(const ReceiptFilter().withCategory('c').isActive, isTrue);
      expect(ReceiptFilter(from: LocalDate(2026, 1, 1)).isActive, isTrue);
    });

    test('changing one part keeps the others', () {
      final f = const ReceiptFilter(text: 'a').withCategory('c').withTo(
            LocalDate(2026, 5, 1),
          );
      expect((f.text, f.categoryId, f.to), ('a', 'c', LocalDate(2026, 5, 1)));
      expect(f.withText('b').categoryId, 'c');
    });
  });

  group('zip', () {
    test('the checksum matches the well-known value', () {
      expect(crc32(utf8.encode('123456789')), 0xCBF43926);
      expect(crc32(const []), 0);
    });

    test('an archive reads back whole, with UTF-8 names', () {
      final a = Uint8List.fromList(List.generate(300, (i) => i % 251));
      final b = Uint8List.fromList(utf8.encode('rasīd'));
      final zip = writeZip(
        [ZipEntry('2026-11-01 Lunch.jpg', a), ZipEntry('رسید.pdf', b)],
        year: 2026,
        month: 11,
        day: 8,
      );
      final entries = readZip(zip);
      expect(entries.map((e) => e.name), ['2026-11-01 Lunch.jpg', 'رسید.pdf']);
      expect(entries[0].bytes, a);
      expect(entries[1].bytes, b);
      expect(entries[0].crc, crc32(a));
    });

    test('an empty archive is still a valid one', () {
      final zip = writeZip(const [], year: 2026, month: 1, day: 1);
      expect(zip.length, 22);
      expect(readZip(zip), isEmpty);
    });
  });
}
