/// The receipt vault's plain logic: what a file may be, how a size is written,
/// what an exported file is called, and the filter. No floating point: sizes
/// are integer bytes and the one decimal of a size is made with integer
/// arithmetic.
library;

import 'package:tf_domain/tf_domain.dart';

/// The largest receipt file, as the file store enforces it.
const int receiptMaxBytes = 10 * 1024 * 1024;

/// The most the export holds in memory at once.
const int receiptExportMaxBytes = 256 * 1024 * 1024;

/// The most entries a plain zip holds.
const int receiptExportMaxEntries = 0xFFFF;

/// Whether an export of [count] receipts whose files add up to [totalBytes]
/// fits the zip format and memory. A file attached to several transactions
/// counts once per receipt, because the archive holds it once per name.
bool exportFits({required int count, required int totalBytes}) =>
    count <= receiptExportMaxEntries && totalBytes <= receiptExportMaxBytes;

/// The media type of a receipt file by its name, or null when it is not a
/// photo or a PDF.
String? receiptMimeOf(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0) return null;
  return switch (name.substring(dot + 1).toLowerCase()) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    'heic' => 'image/heic',
    'pdf' => 'application/pdf',
    _ => null,
  };
}

/// Whether Flutter can draw [mime] as a picture (HEIC and PDF it cannot).
bool canPreview(String mime) =>
    mime == 'image/jpeg' || mime == 'image/png' || mime == 'image/webp';

/// A file extension for [mime], for the name of an exported file.
String extensionOf(String mime) => switch (mime) {
      'image/jpeg' => 'jpg',
      'image/png' => 'png',
      'image/webp' => 'webp',
      'image/heic' => 'heic',
      'application/pdf' => 'pdf',
      _ => 'bin',
    };

enum SizeUnit { bytes, kilobytes, megabytes, gigabytes }

/// A size as a number with at most one decimal and a unit: `1.5` `megabytes`.
/// Integer arithmetic only; the decimal is truncated, never rounded up, so a
/// size is never shown larger than it is.
({String value, SizeUnit unit}) sizeText(int bytes) {
  const kb = 1024;
  const mb = 1024 * kb;
  const gb = 1024 * mb;
  if (bytes < kb) return (value: '$bytes', unit: SizeUnit.bytes);
  final (int, SizeUnit) scale = bytes >= gb
      ? (gb, SizeUnit.gigabytes)
      : bytes >= mb
          ? (mb, SizeUnit.megabytes)
          : (kb, SizeUnit.kilobytes);
  final tenths = bytes * 10 ~/ scale.$1;
  final whole = tenths ~/ 10;
  final tenth = tenths % 10;
  return (
    value: tenth == 0 ? '$whole' : '$whole.$tenth',
    unit: scale.$2,
  );
}

/// What narrows the vault.
final class ReceiptFilter {
  const ReceiptFilter({this.from, this.to, this.categoryId, this.text = ''});

  final LocalDate? from;
  final LocalDate? to;
  final String? categoryId;
  final String text;

  bool get isActive =>
      from != null ||
      to != null ||
      categoryId != null ||
      text.trim().isNotEmpty;

  ReceiptFilter withFrom(LocalDate? v) =>
      ReceiptFilter(from: v, to: to, categoryId: categoryId, text: text);
  ReceiptFilter withTo(LocalDate? v) =>
      ReceiptFilter(from: from, to: v, categoryId: categoryId, text: text);
  ReceiptFilter withCategory(String? v) =>
      ReceiptFilter(from: from, to: to, categoryId: v, text: text);
  ReceiptFilter withText(String v) =>
      ReceiptFilter(from: from, to: to, categoryId: categoryId, text: v);

  @override
  bool operator ==(Object other) =>
      other is ReceiptFilter &&
      other.from == from &&
      other.to == to &&
      other.categoryId == categoryId &&
      other.text == text;

  @override
  int get hashCode => Object.hash(from, to, categoryId, text);
}

/// Path characters, control characters (C0 and C1), and the invisible
/// direction marks and isolates that can make a name read as another one
/// (`gpj.exe` written backwards after a right-to-left override).
final RegExp _unsafe = RegExp(
  r'[\\/:*?"<>|\x00-\x1f\x7f-\x9f]',
);

/// Zero-width characters, direction marks, embeddings, overrides and isolates,
/// and the byte order mark: nothing visible, but they can reorder a name.
bool _isInvisible(int rune) =>
    (rune >= 0x200b && rune <= 0x200f) ||
    (rune >= 0x202a && rune <= 0x202e) ||
    (rune >= 0x2066 && rune <= 0x2069) ||
    rune == 0xfeff;

/// A safe file name stem from a date and a description:
/// `2026-11-01 Lunch with Ali`. Path characters and control characters are
/// removed, runs of space collapse, and it is cut at 80 characters.
String exportStem(LocalDate date, String? description) {
  final day = '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
  final clean = String.fromCharCodes(
    (description ?? '').runes.map((r) => _isInvisible(r) ? 0x20 : r),
  ).replaceAll(_unsafe, ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  final cut = String.fromCharCodes(clean.runes.take(80)).trim();
  return cut.isEmpty ? day : '$day $cut';
}

/// Makes every name in [names] unique by numbering repeats before the
/// extension: `a.jpg`, `a (2).jpg`, `a (3).jpg`. Case-insensitive, because a
/// zip extracted on Windows treats `A.jpg` and `a.jpg` as one file.
List<String> uniqueNames(List<String> names) {
  final seen = <String, int>{};
  final out = <String>[];
  for (final name in names) {
    final key = name.toLowerCase();
    final n = (seen[key] ?? 0) + 1;
    seen[key] = n;
    if (n == 1) {
      out.add(name);
      continue;
    }
    final dot = name.lastIndexOf('.');
    final stem = dot < 0 ? name : name.substring(0, dot);
    final ext = dot < 0 ? '' : name.substring(dot);
    var candidate = '$stem ($n)$ext';
    var bump = n;
    while (seen.containsKey(candidate.toLowerCase())) {
      bump++;
      candidate = '$stem ($bump)$ext';
    }
    seen[candidate.toLowerCase()] = 1;
    out.add(candidate);
  }
  return out;
}
