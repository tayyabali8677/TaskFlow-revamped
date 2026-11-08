/// A minimal zip writer for the receipt export: stored (uncompressed) entries,
/// because receipts are photos and PDFs that are already compressed, so a
/// compressor would cost time and gain nothing. Names are UTF-8. No dependency.
///
/// Limits of the plain format (no zip64): at most 65,535 entries and under
/// 4 GiB; the export is capped far below that.
library;

import 'dart:convert';
import 'dart:typed_data';

/// One file to put in the archive.
final class ZipEntry {
  const ZipEntry(this.name, this.bytes);

  final String name;
  final Uint8List bytes;
}

final List<int> _crcTable = _makeTable();

List<int> _makeTable() {
  final table = List<int>.filled(256, 0);
  for (var n = 0; n < 256; n++) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1);
    }
    table[n] = c;
  }
  return table;
}

/// The CRC-32 of [data] (the checksum zip stores).
int crc32(List<int> data) {
  var c = 0xFFFFFFFF;
  for (final b in data) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

/// Writes [entries] as a zip archive. [year], [month], [day] stamp every entry
/// (DOS dates start in 1980).
Uint8List writeZip(
  List<ZipEntry> entries, {
  required int year,
  required int month,
  required int day,
}) {
  if (entries.length > 0xFFFF) {
    throw ArgumentError.value(entries.length, 'entries', 'too many for a zip');
  }
  final dosDate =
      (((year < 1980 ? 1980 : year) - 1980) << 9) | (month << 5) | day;
  final out = BytesBuilder(copy: false);
  final central = BytesBuilder(copy: false);

  void u16(BytesBuilder b, int v) => b.add([v & 0xFF, (v >> 8) & 0xFF]);
  void u32(BytesBuilder b, int v) => b.add([
        v & 0xFF,
        (v >> 8) & 0xFF,
        (v >> 16) & 0xFF,
        (v >> 24) & 0xFF,
      ]);

  for (final e in entries) {
    final name = utf8.encode(e.name);
    final crc = crc32(e.bytes);
    final offset = out.length;
    // Local file header.
    u32(out, 0x04034b50);
    u16(out, 20); // version needed
    u16(out, 0x0800); // flags: UTF-8 names
    u16(out, 0); // method: stored
    u16(out, 0); // time
    u16(out, dosDate);
    u32(out, crc);
    u32(out, e.bytes.length);
    u32(out, e.bytes.length);
    u16(out, name.length);
    u16(out, 0); // extra
    out.add(name);
    out.add(e.bytes);
    // Central directory entry.
    u32(central, 0x02014b50);
    u16(central, 20); // made by
    u16(central, 20); // needed
    u16(central, 0x0800);
    u16(central, 0);
    u16(central, 0);
    u16(central, dosDate);
    u32(central, crc);
    u32(central, e.bytes.length);
    u32(central, e.bytes.length);
    u16(central, name.length);
    u16(central, 0); // extra
    u16(central, 0); // comment
    u16(central, 0); // disk
    u16(central, 0); // internal attributes
    u32(central, 0); // external attributes
    u32(central, offset);
    central.add(name);
  }
  final cdOffset = out.length;
  final cd = central.takeBytes();
  out.add(cd);
  // End of central directory.
  u32(out, 0x06054b50);
  u16(out, 0);
  u16(out, 0);
  u16(out, entries.length);
  u16(out, entries.length);
  u32(out, cd.length);
  u32(out, cdOffset);
  u16(out, 0);
  return out.takeBytes();
}
