/// One column's value together with the clock of the write that set it.
library;

import 'package:tf_domain/tf_domain.dart';

import 'canonical_json.dart';

/// A single field of a replicated row.
///
/// [hlc] is the canonical 34 character clock of the write that produced
/// [value]. Clocks are compared as strings: the format is fixed width
/// lowercase hex, so byte order is causal order (04-SYNC-READINESS 5.1.1).
///
/// [prev] is the clock this field held on the writer's device just before the
/// write. It is what lets a receiver tell a sequential edit (the writer saw my
/// version) from a concurrent one (the writer never saw it), which is how long
/// text conflicts are detected without a version vector.
final class FieldValue {
  FieldValue(Object? value, String hlc, {String? prev})
      : value = freezeJson(value),
        hlc = _requireHlc(hlc, 'hlc'),
        prev = prev == null ? null : _requireHlc(prev, 'prev');

  /// Decodes the wire form `{"v": value, "h": hlc, "p": prev?}`.
  factory FieldValue.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw FormatException('A field must be an object', json);
    }
    if (!json.containsKey('v')) {
      throw FormatException('A field needs a value ("v")', json);
    }
    final h = json['h'];
    if (h is! String || Hlc.tryParse(h) == null) {
      throw FormatException('A field needs a canonical clock ("h")', json);
    }
    final p = json['p'];
    if (p != null && (p is! String || Hlc.tryParse(p) == null)) {
      throw FormatException('"p" must be a canonical clock', json);
    }
    try {
      return FieldValue(json['v'], h, prev: p as String?);
    } on ArgumentError catch (e) {
      throw FormatException('Bad field value: ${e.message}', json);
    }
  }

  /// A JSON value: null, bool, int, double, String, List or Map. Unmodifiable.
  final Object? value;

  /// Clock of the write that set [value].
  final String hlc;

  /// Clock this field held before that write on the writer's device, or null
  /// when unknown or when the write created the field.
  final String? prev;

  /// [value] in canonical JSON. Used for equality and for deterministic
  /// tie-breaks, so it is computed once.
  late final String canonicalValue = canonicalJson(value);

  /// The wire form.
  Map<String, Object?> toJson() => {
        'v': value,
        'h': hlc,
        if (prev != null) 'p': prev,
      };

  @override
  bool operator ==(Object other) =>
      other is FieldValue &&
      other.hlc == hlc &&
      other.prev == prev &&
      other.canonicalValue == canonicalValue;

  @override
  int get hashCode => Object.hash(hlc, prev, canonicalValue);

  @override
  String toString() => 'FieldValue($canonicalValue @ $hlc'
      '${prev == null ? '' : ' prev $prev'})';

  static String _requireHlc(String s, String name) {
    if (Hlc.tryParse(s) == null) {
      throw ArgumentError.value(s, name, 'Not a canonical HLC');
    }
    return s;
  }
}
