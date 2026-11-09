/// The ten custom field types (S-89, 00 section 2.1.1) as pure rules: what a
/// value looks like in storage, how typed text becomes one, and when a stored
/// value no longer fits its field.
///
/// A value is JSON text in `custom_field_values.value_json`. A field's type
/// never changes (the repository refuses), so a value that does not fit is
/// either damaged or from another version; [validateFieldValue] reports it and
/// the screen shows it as empty rather than throwing.
///
/// Time zones are not validated here: the zone database lives in the app. The
/// location field opens as a `geo:` uri with an OpenStreetMap web fallback,
/// never Google Maps (unreliable where the owner lives).
library;

import 'dart:convert';

import '../nlp/nlp_text.dart' show normaliseDigitsKeepLength;
import '../value_objects/local_date.dart';

/// The field types, in the order the editor offers them.
enum CustomFieldKind {
  text('text'),
  number('number'),
  url('url'),
  checkbox('checkbox'),
  select('select'),
  rating('rating'),
  date('date'),
  worldClock('world_clock'),
  location('location'),
  button('button');

  const CustomFieldKind(this.dbValue);

  /// Stable string stored in `custom_field_defs.field_type`.
  final String dbValue;

  /// Null for a type this build does not know (an older or newer version).
  static CustomFieldKind? fromDb(String value) {
    for (final k in values) {
      if (k.dbValue == value) return k;
    }
    return null;
  }
}

/// Why a value was refused.
enum FieldProblem {
  notANumber,
  notAUrl,
  notADate,
  notAnOption,
  outOfRange,
  wrongShape,
}

/// What typed text turned into.
sealed class FieldParse {
  const FieldParse();
}

/// A value to store.
final class FieldOk extends FieldParse {
  const FieldOk(this.json);
  final String json;

  @override
  bool operator ==(Object other) => other is FieldOk && other.json == json;

  @override
  int get hashCode => json.hashCode;
}

/// Blank input: the value is cleared.
final class FieldCleared extends FieldParse {
  const FieldCleared();

  @override
  bool operator ==(Object other) => other is FieldCleared;

  @override
  int get hashCode => 1;
}

final class FieldInvalid extends FieldParse {
  const FieldInvalid(this.problem);
  final FieldProblem problem;

  @override
  bool operator ==(Object other) =>
      other is FieldInvalid && other.problem == problem;

  @override
  int get hashCode => problem.hashCode;
}

/// Turns what a person typed into a value for a text-entry type (text, number,
/// url, date, rating, select). The other types are edited with their own
/// controls and build their values directly.
FieldParse parseFieldInput(
  CustomFieldKind kind,
  String input, {
  List<String> options = const [],
}) {
  final text = input.trim();
  if (text.isEmpty) return const FieldCleared();
  switch (kind) {
    case CustomFieldKind.text:
      return FieldOk(jsonEncode(text));
    case CustomFieldKind.number:
      final n = parseNumberInput(text);
      if (n == null || n.isNaN || n.isInfinite) {
        return const FieldInvalid(FieldProblem.notANumber);
      }
      return FieldOk(jsonEncode(n));
    case CustomFieldKind.url:
      final url = _normaliseUrl(text);
      return url == null
          ? const FieldInvalid(FieldProblem.notAUrl)
          : FieldOk(jsonEncode(url));
    case CustomFieldKind.date:
      return LocalDate.tryParse(text) != null
          ? FieldOk(jsonEncode(text))
          : const FieldInvalid(FieldProblem.notADate);
    case CustomFieldKind.rating:
      final n = int.tryParse(text);
      if (n == null) return const FieldInvalid(FieldProblem.notANumber);
      if (n == 0) return const FieldCleared();
      if (n < 1 || n > 5) return const FieldInvalid(FieldProblem.outOfRange);
      return FieldOk('$n');
    case CustomFieldKind.select:
      return options.contains(text)
          ? FieldOk(jsonEncode(text))
          : const FieldInvalid(FieldProblem.notAnOption);
    case CustomFieldKind.checkbox:
    case CustomFieldKind.worldClock:
    case CustomFieldKind.location:
    case CustomFieldKind.button:
      return const FieldInvalid(FieldProblem.wrongShape);
  }
}

/// A number as a person types it, or null.
///
/// Understands Arabic-Indic and Persian digits, the Arabic decimal and
/// thousands separators, a decimal comma ("1,5"), grouped thousands ("1,234",
/// "1.234,5", "1 234") and the Unicode minus. Only plain decimal notation (and
/// an exponent) is accepted: Dart's own parser would also take hexadecimal
/// text ("0x1F"), "Infinity" and "NaN".
num? parseNumberInput(String input) {
  var s = normaliseDigitsKeepLength(input.trim())
      .replaceAll('−', '-')
      .replaceAll(RegExp('[\\s   ]'), '');
  if (s.isEmpty) return null;
  final dots = '.'.allMatches(s).length;
  final commas = ','.allMatches(s).length;
  if (dots > 0 && commas > 0) {
    final decimal = s.lastIndexOf('.') > s.lastIndexOf(',') ? '.' : ',';
    final group = decimal == '.' ? ',' : '.';
    if (s.split(decimal).length > 2) return null;
    s = s.replaceAll(group, '').replaceAll(decimal, '.');
  } else if (commas > 0) {
    final tail = s.length - s.lastIndexOf(',') - 1;
    s = commas == 1 && tail != 3
        ? s.replaceAll(',', '.')
        : s.replaceAll(',', '');
  } else if (dots > 1) {
    s = s.replaceAll('.', '');
  }
  if (!RegExp(r'^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$').hasMatch(s)) {
    return null;
  }
  return num.tryParse(s.startsWith('+') ? s.substring(1) : s);
}

String? _normaliseUrl(String text) {
  if (text.contains(RegExp(r'\s'))) return null;
  final hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:').hasMatch(text);
  if (!hasScheme) {
    if (!text.contains('.')) return null;
    return _normaliseUrl('https://$text');
  }
  final uri = Uri.tryParse(text);
  if (uri == null) return null;
  final scheme = uri.scheme.toLowerCase();
  if (scheme == 'mailto') return uri.path.contains('@') ? text : null;
  if (scheme != 'http' && scheme != 'https') return null;
  return uri.host.isEmpty ? null : text;
}

/// Why [valueJson] does not fit a field of [kind], or null when it does.
FieldProblem? validateFieldValue(
  CustomFieldKind kind,
  String valueJson, {
  List<String> options = const [],
}) {
  final Object? v;
  try {
    v = jsonDecode(valueJson);
  } on FormatException {
    return FieldProblem.wrongShape;
  }
  switch (kind) {
    case CustomFieldKind.text:
      return v is String ? null : FieldProblem.wrongShape;
    case CustomFieldKind.number:
      return v is num ? null : FieldProblem.notANumber;
    case CustomFieldKind.url:
      return v is String && _normaliseUrl(v) != null
          ? null
          : FieldProblem.notAUrl;
    case CustomFieldKind.checkbox:
      return v is bool ? null : FieldProblem.wrongShape;
    case CustomFieldKind.select:
      if (v is! String) return FieldProblem.wrongShape;
      return options.contains(v) ? null : FieldProblem.notAnOption;
    case CustomFieldKind.rating:
      if (v is! int) return FieldProblem.wrongShape;
      return v >= 1 && v <= 5 ? null : FieldProblem.outOfRange;
    case CustomFieldKind.date:
      return v is String && LocalDate.tryParse(v) != null
          ? null
          : FieldProblem.notADate;
    case CustomFieldKind.worldClock:
      return WorldClockValue.decode(valueJson) == null
          ? FieldProblem.wrongShape
          : null;
    case CustomFieldKind.location:
      return LocationValue.decode(valueJson) == null
          ? FieldProblem.wrongShape
          : null;
    case CustomFieldKind.button:
      return v is Map ? null : FieldProblem.wrongShape;
  }
}

// ─── Select options ───────────────────────────────────────────────────────

/// Options as stored: trimmed, non-blank, unique (case-sensitive), in order.
String encodeSelectOptions(Iterable<String> options) {
  final seen = <String>{};
  final out = <String>[];
  for (final o in options) {
    final t = o.trim();
    if (t.isNotEmpty && seen.add(t)) out.add(t);
  }
  return jsonEncode(out);
}

List<String> decodeSelectOptions(String json) {
  try {
    final v = jsonDecode(json);
    if (v is List) {
      return [
        for (final o in v)
          if (o is String) o,
      ];
    }
  } on FormatException {
    // Falls through.
  }
  return const [];
}

// ─── World clock ──────────────────────────────────────────────────────────

/// An IANA zone id and the name shown for it.
final class WorldClockValue {
  WorldClockValue({required this.zone, this.label = ''});

  final String zone;
  final String label;

  String encode() => jsonEncode({'zone': zone, 'label': label});

  static WorldClockValue? decode(String json) {
    try {
      final v = jsonDecode(json);
      if (v is! Map) return null;
      final zone = v['zone'];
      final label = v['label'];
      if (zone is! String || zone.trim().isEmpty) return null;
      return WorldClockValue(zone: zone, label: label is String ? label : '');
    } on FormatException {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is WorldClockValue && other.zone == zone && other.label == label;

  @override
  int get hashCode => Object.hash(zone, label);
}

// ─── Location ─────────────────────────────────────────────────────────────

/// A place: free text, and optionally a point.
final class LocationValue {
  LocationValue({required this.address, this.lat, this.lng});

  final String address;
  final double? lat;
  final double? lng;

  bool get hasPoint => lat != null && lng != null;

  String encode() => jsonEncode({
        'address': address,
        if (hasPoint) 'lat': lat,
        if (hasPoint) 'lng': lng,
      });

  static LocationValue? decode(String json) {
    try {
      final v = jsonDecode(json);
      if (v is! Map) return null;
      final address = v['address'];
      if (address is! String || address.trim().isEmpty) return null;
      final lat = v['lat'];
      final lng = v['lng'];
      if ((lat == null) != (lng == null)) return null;
      if (lat != null) {
        if (lat is! num || lng is! num) return null;
        if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
        return LocationValue(
          address: address.trim(),
          lat: lat.toDouble(),
          lng: lng.toDouble(),
        );
      }
      return LocationValue(address: address.trim());
    } on FormatException {
      return null;
    }
  }

  /// The `geo:` uri a map app on the device opens.
  Uri geoUri() => Uri.parse(
        hasPoint
            ? 'geo:$lat,$lng?q=$lat,$lng(${Uri.encodeComponent(address)})'
            : 'geo:0,0?q=${Uri.encodeComponent(address)}',
      );

  /// The web page used when no app handles `geo:`: OpenStreetMap.
  Uri webUri() => hasPoint
      ? Uri.https('www.openstreetmap.org', '/', {
          'mlat': '$lat',
          'mlon': '$lng',
        })
      : Uri.https('www.openstreetmap.org', '/search', {'query': address});

  @override
  bool operator ==(Object other) =>
      other is LocationValue &&
      other.address == address &&
      other.lat == lat &&
      other.lng == lng;

  @override
  int get hashCode => Object.hash(address, lat, lng);
}

// ─── Button ───────────────────────────────────────────────────────────────

/// What a button field does when it is pressed (the old app's four).
enum ButtonAction {
  complete('complete'),
  notify('notify'),
  log('log'),
  duplicate('duplicate');

  const ButtonAction(this.dbValue);
  final String dbValue;

  static ButtonAction? fromDb(String v) {
    for (final a in values) {
      if (a.dbValue == v) return a;
    }
    return null;
  }
}

/// A button field's definition, kept in the field's `options_json`.
final class ButtonSpec {
  ButtonSpec({required this.action, required this.label});

  final ButtonAction action;
  final String label;

  String encode() => jsonEncode({'action': action.dbValue, 'label': label});

  static ButtonSpec? decode(String json) {
    try {
      final v = jsonDecode(json);
      if (v is! Map) return null;
      final action = v['action'];
      final label = v['label'];
      if (action is! String || label is! String) return null;
      final a = ButtonAction.fromDb(action);
      return a == null ? null : ButtonSpec(action: a, label: label);
    } on FormatException {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is ButtonSpec && other.action == action && other.label == label;

  @override
  int get hashCode => Object.hash(action, label);
}

/// How many times a task's button was pressed; 0 for no or damaged value.
int buttonClicks(String? valueJson) {
  if (valueJson == null) return 0;
  try {
    final v = jsonDecode(valueJson);
    if (v is Map && v['clicks'] is int && (v['clicks'] as int) >= 0) {
      return v['clicks'] as int;
    }
  } on FormatException {
    // Counts as none.
  }
  return 0;
}

/// The value after one more press at [nowMillis].
String nextButtonValue(String? valueJson, int nowMillis) =>
    jsonEncode({'clicks': buttonClicks(valueJson) + 1, 'lastAt': nowMillis});
