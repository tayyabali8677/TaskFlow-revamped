/// User content in an Urdu or Arabic sentence is isolated (P9-T04): every
/// `String` placeholder in `app_ur.arb` and `app_ar.arb` sits between a
/// first-strong isolate and a pop, so a Latin task title cannot reorder the
/// words around it and an Urdu one cannot be reordered by them.
///
/// English, Spanish and Chinese read left to right; they stay free of control
/// characters (their tests compare plain text).
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/l10n/l10n.dart';

const _fsi = '\u2068';
const _pdi = '\u2069';

Map<String, dynamic> _arb(String locale) =>
    jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  final en = _arb('en');
  // key -> names of its String placeholders
  final strings = <String, List<String>>{
    for (final e in en.entries)
      if (e.key.startsWith('@') && e.value is Map)
        if (((e.value as Map)['placeholders'] as Map?)
                ?.entries
                .where(
                    (p) => ((p.value as Map)['type'] ?? 'String') == 'String')
                .map((p) => p.key as String)
                .toList()
            case final names? when names.isNotEmpty)
          e.key.substring(1): names,
  };

  test('English has String placeholders to check', () {
    expect(strings.length, greaterThan(100));
  });

  for (final locale in ['ur', 'ar']) {
    test('$locale isolates every String placeholder', () {
      final arb = _arb(locale);
      final bare = <String>[];
      for (final MapEntry(key: key, value: names) in strings.entries) {
        final text = arb[key];
        if (text is! String) continue;
        for (final name in names) {
          // A placeholder that is only a select or plural variable is not
          // user text; `{name}` on its own is.
          if (text.contains('{$name}') && !text.contains('$_fsi{$name}$_pdi')) {
            bare.add('$key {$name}');
          }
        }
      }
      expect(bare, isEmpty, reason: 'wrap with \\u2068 and \\u2069');
    });
  }

  test('the Urdu sentence carries the title inside an isolate', () {
    final l10n = lookupAppLocalizations(const Locale('ur'));
    final text = l10n.readingMenuLabel('Call Ali?');
    expect(text, contains('$_fsi' 'Call Ali?' '$_pdi'));
    expect(text, endsWith('کے اعمال'));
  });

  test('English text carries no direction controls', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(l10n.readingMenuLabel('Call Ali?'), 'Actions for Call Ali?');
  });
}
