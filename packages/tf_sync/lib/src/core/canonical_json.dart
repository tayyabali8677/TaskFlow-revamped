/// Canonical JSON: one byte string per value, whatever order its maps were
/// built in.
///
/// Segment digests, state digests and value equality all hash or compare this
/// text, so two devices holding the same data must produce the same bytes.
/// Rules: object keys sorted by UTF-16 code unit order at every depth, no
/// whitespace, numbers exactly as Dart prints them (so `1` and `1.0` stay
/// different values), strings escaped by the standard encoder.
library;

import 'dart:convert';

/// Encodes [value] as canonical JSON.
///
/// Accepts null, bool, int, finite double, String, List and Map with String
/// keys. Anything else throws [ArgumentError]: a value that cannot be written
/// the same way everywhere must not enter the wire model.
String canonicalJson(Object? value) {
  final out = StringBuffer();
  _write(out, value);
  return out.toString();
}

void _write(StringBuffer out, Object? v) {
  switch (v) {
    case null:
      out.write('null');
    case bool():
      out.write(v ? 'true' : 'false');
    case int():
      out.write(v.toString());
    case double():
      if (!v.isFinite) {
        throw ArgumentError.value(v, 'value', 'NaN and infinity are not JSON');
      }
      out.write(jsonEncode(v));
    case String():
      out.write(jsonEncode(v));
    case List<Object?>():
      out.write('[');
      for (var i = 0; i < v.length; i++) {
        if (i > 0) out.write(',');
        _write(out, v[i]);
      }
      out.write(']');
    case Map<Object?, Object?>():
      final keys = <String>[];
      for (final k in v.keys) {
        if (k is! String) {
          throw ArgumentError.value(k, 'value', 'JSON object keys are strings');
        }
        keys.add(k);
      }
      keys.sort();
      out.write('{');
      for (var i = 0; i < keys.length; i++) {
        if (i > 0) out.write(',');
        out.write(jsonEncode(keys[i]));
        out.write(':');
        _write(out, v[keys[i]]);
      }
      out.write('}');
    default:
      throw ArgumentError.value(
        v,
        'value',
        'Not a JSON value (${v.runtimeType})',
      );
  }
}

/// Deep-copies [value] into unmodifiable lists and maps, validating it on the
/// way. The copy cannot change after it has been wrapped in a [FieldValue], so
/// a cached canonical form can never go stale.
Object? freezeJson(Object? value) {
  switch (value) {
    case null || bool() || int() || String():
      return value;
    case double():
      if (!value.isFinite) {
        throw ArgumentError.value(
          value,
          'value',
          'NaN and infinity are not JSON',
        );
      }
      return value;
    case List<Object?>():
      return List<Object?>.unmodifiable(value.map(freezeJson));
    case Map<Object?, Object?>():
      final copy = <String, Object?>{};
      for (final e in value.entries) {
        final k = e.key;
        if (k is! String) {
          throw ArgumentError.value(k, 'value', 'JSON object keys are strings');
        }
        copy[k] = freezeJson(e.value);
      }
      return Map<String, Object?>.unmodifiable(copy);
    default:
      throw ArgumentError.value(
        value,
        'value',
        'Not a JSON value (${value.runtimeType})',
      );
  }
}
