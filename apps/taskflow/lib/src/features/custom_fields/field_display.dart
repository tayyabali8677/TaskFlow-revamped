/// A custom field value as one line of text for cards (the gallery). The
/// detail panel has real editors; a card only reads.
library;

import 'dart:convert';

import 'package:tf_domain/tf_domain.dart';

import '../../l10n/l10n.dart';
import 'custom_fields_providers.dart';

/// The text to show for [valueJson] of [field], or null when there is nothing
/// worth a line (a value that does not fit, a false checkbox, a button).
String? fieldCardText(
    AppLocalizations l10n, FieldView field, String valueJson) {
  final kind = field.kind;
  if (kind == null || kind == CustomFieldKind.button) return null;
  if (validateFieldValue(kind, valueJson, options: field.options) != null) {
    return null;
  }
  final Object? v = jsonDecode(valueJson);
  switch (kind) {
    case CustomFieldKind.text:
    case CustomFieldKind.url:
    case CustomFieldKind.select:
    case CustomFieldKind.date:
      return v as String;
    case CustomFieldKind.number:
      final n = v as num;
      return n == n.toInt() ? '${n.toInt()}' : '$n';
    case CustomFieldKind.checkbox:
      return v == true ? l10n.galleryFieldYes : null;
    case CustomFieldKind.rating:
      return l10n.galleryFieldRating(v as int);
    case CustomFieldKind.worldClock:
      final c = WorldClockValue.decode(valueJson)!;
      return c.label.isEmpty ? c.zone : c.label;
    case CustomFieldKind.location:
      return LocationValue.decode(valueJson)!.address;
    case CustomFieldKind.button:
      return null;
  }
}
