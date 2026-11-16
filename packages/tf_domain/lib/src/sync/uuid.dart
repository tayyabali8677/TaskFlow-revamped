/// UUID generation and parsing, implementing `docs/specs/04-SYNC-READINESS.md`
/// sections 4.1 and 7.
///
/// Two versions are used, for two different reasons:
///
/// * **v7** for ordinary primary keys. Time-ordered, so sequential inserts keep
///   B-tree locality. v4 scatters inserts across the whole key space, which
///   turns every insert into a random page write and fragments the index.
/// * **v5** for rows with a natural uniqueness key. Deterministic, so two
///   devices that independently record the same fact produce the same id and
///   the merge is an ordinary last-writer-wins on one row rather than a
///   duplicate to detect and reconcile.
///
/// Both are the real RFC 9562 layouts, not a bespoke scheme. That matters
/// because the ids leave this app: they go into exports, backups and any
/// future sync transport, and an interoperable id costs nothing here.
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// A 128-bit UUID.
///
/// Immutable, compared by value, and rendered in the canonical lowercase
/// 8-4-4-4-12 form. Case matters: these are stored as TEXT and compared with
/// `COLLATE BINARY`, so a mixed-case writer would break equality in SQL while
/// still looking correct in Dart. Uppercase is therefore rejected on parse
/// rather than normalised, the same rule [Hlc] applies for the same reason.
final class Uuid implements Comparable<Uuid> {
  Uuid._(this._bytes);

  /// Wraps exactly 16 bytes.
  factory Uuid.fromBytes(List<int> bytes) {
    if (bytes.length != 16) {
      throw ArgumentError.value(
        bytes.length,
        'bytes',
        'a UUID is exactly 16 bytes',
      );
    }
    return Uuid._(Uint8List.fromList(bytes));
  }

  /// Parses the canonical `8-4-4-4-12` lowercase hex form.
  ///
  /// Strict on purpose. Braced forms, urn prefixes, uppercase and missing
  /// hyphens are all rejected, because accepting them means two spellings of
  /// one id can reach the database and only one of them will match a foreign
  /// key lookup.
  factory Uuid.parse(String value) {
    if (value.length != 36) {
      throw FormatException(
        'A UUID is exactly 36 characters, got ${value.length}',
        value,
      );
    }
    if (value[8] != '-' ||
        value[13] != '-' ||
        value[18] != '-' ||
        value[23] != '-') {
      throw FormatException('Hyphens must fall at 8, 13, 18 and 23', value);
    }

    final bytes = Uint8List(16);
    var out = 0;
    for (var i = 0; i < 36; i++) {
      if (i == 8 || i == 13 || i == 18 || i == 23) continue;
      final high = _hexDigit(value, i);
      final low = _hexDigit(value, ++i);
      bytes[out++] = (high << 4) | low;
    }
    return Uuid._(bytes);
  }

  /// A time-ordered v7 UUID for use as a primary key.
  ///
  /// The leading 48 bits are the Unix millisecond, so ids generated later sort
  /// later. Within a single millisecond the remaining 74 random bits decide the
  /// order, which is unspecified but collision-free in any realistic volume.
  /// Ordering across milliseconds is what buys index locality; ordering inside
  /// one is not something this app needs.
  ///
  /// [at] and [random] exist so tests can pin both halves and assert an exact
  /// layout. Production callers pass neither.
  factory Uuid.v7({DateTime? at, Random? random}) {
    final millis = (at ?? DateTime.now()).millisecondsSinceEpoch;
    if (millis < 0) {
      throw ArgumentError.value(
        at,
        'at',
        'v7 encodes an unsigned 48-bit Unix millisecond, so pre-1970 '
            'timestamps have no representation',
      );
    }
    if (millis > 0xFFFFFFFFFFFF) {
      throw ArgumentError.value(at, 'at', 'timestamp overflows 48 bits');
    }

    final rng = random ?? _secureRandom;
    final bytes = Uint8List(16);

    // 48-bit big-endian millisecond.
    bytes[0] = (millis >> 40) & 0xFF;
    bytes[1] = (millis >> 32) & 0xFF;
    bytes[2] = (millis >> 24) & 0xFF;
    bytes[3] = (millis >> 16) & 0xFF;
    bytes[4] = (millis >> 8) & 0xFF;
    bytes[5] = millis & 0xFF;

    for (var i = 6; i < 16; i++) {
      bytes[i] = rng.nextInt(256);
    }

    _applyVersionAndVariant(bytes, 7);
    return Uuid._(bytes);
  }

  /// The Unix millisecond a v7 id in its text form was made at, or null when
  /// [id] is not a well-formed v7 UUID (an imported id, a v4 or v5 id).
  static int? v7Millis(String id) {
    if (id.length != 36 || id[14] != '7' || !_v7Text.hasMatch(id)) return null;
    return int.parse(id.substring(0, 8) + id.substring(9, 13), radix: 16);
  }

  static final RegExp _v7Text = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-7[0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-'
    r'[0-9a-fA-F]{12}$',
  );

  /// A deterministic v5 UUID: `sha1(namespace ++ utf8(name))`, truncated.
  ///
  /// The same [namespace] and [name] always produce the same id, on any device,
  /// forever. That is the whole point: see
  /// `docs/specs/04-SYNC-READINESS.md` section 7. Two devices that log the same
  /// habit on the same day offline both compute one id, so the unique
  /// constraint and the primary key agree by construction instead of colliding
  /// on merge.
  factory Uuid.v5(Uuid namespace, String name) {
    final input = <int>[...namespace.bytes, ...utf8.encode(name)];
    final digest = sha1.convert(input).bytes;
    final bytes = Uint8List.fromList(digest.sublist(0, 16));
    _applyVersionAndVariant(bytes, 5);
    return Uuid._(bytes);
  }

  /// The all-zero UUID. Used as a sentinel in tests, never stored.
  static final Uuid nil = Uuid._(Uint8List(16));

  static final Random _secureRandom = Random.secure();

  final Uint8List _bytes;

  /// A defensive copy of the raw 16 bytes.
  Uint8List get bytes => Uint8List.fromList(_bytes);

  /// The RFC version nibble: 7 for a generated key, 5 for a derived one.
  int get version => (_bytes[6] >> 4) & 0x0F;

  /// The Unix millisecond encoded in a v7 UUID.
  ///
  /// Throws for any other version, rather than returning a meaningless number
  /// read out of random bits.
  int get v7Timestamp {
    if (version != 7) {
      throw StateError('Only a v7 UUID carries a timestamp, this is v$version');
    }
    var millis = 0;
    for (var i = 0; i < 6; i++) {
      millis = (millis << 8) | _bytes[i];
    }
    return millis;
  }

  /// Sets the 4 version bits and the 2 variant bits in place.
  ///
  /// Every UUID version does this; only the payload differs. Skipping it would
  /// produce a value that looks like a UUID but reports the wrong version to
  /// anything that inspects it.
  static void _applyVersionAndVariant(Uint8List bytes, int version) {
    bytes[6] = (bytes[6] & 0x0F) | (version << 4);
    bytes[8] = (bytes[8] & 0x3F) | 0x80;
  }

  static int _hexDigit(String value, int index) {
    final code = value.codeUnitAt(index);
    if (code >= 0x30 && code <= 0x39) return code - 0x30; // 0-9
    if (code >= 0x61 && code <= 0x66) return code - 0x61 + 10; // a-f
    if (code >= 0x41 && code <= 0x46) {
      throw FormatException(
        'UUIDs are stored lowercase. Uppercase hex compares unequal under '
        'COLLATE BINARY, so it is rejected here rather than normalised',
        value,
        index,
      );
    }
    throw FormatException('Not a hex digit', value, index);
  }

  /// Byte order equals string order, which is what makes `ORDER BY id` on a
  /// v7 column return rows in creation order.
  @override
  int compareTo(Uuid other) {
    for (var i = 0; i < 16; i++) {
      final diff = _bytes[i] - other._bytes[i];
      if (diff != 0) return diff;
    }
    return 0;
  }

  @override
  bool operator ==(Object other) => other is Uuid && compareTo(other) == 0;

  @override
  int get hashCode => Object.hashAll(_bytes);

  @override
  String toString() {
    final buffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      if (i == 4 || i == 6 || i == 8 || i == 10) buffer.write('-');
      buffer.write(_bytes[i].toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
