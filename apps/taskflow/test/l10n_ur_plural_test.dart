/// Urdu plural forms (P9-T03a). CLDR gives Urdu two categories, `one` (exactly
/// 1) and `other`, so every count from 0 to 100 reads from those two branches
/// plus any explicit `=0` the English message also has. The table below pins
/// the rendered text for the counts the plan names: 0, 1, 2, 3, 11 and 100.
/// The ARB tests then check every plural in `app_ur.arb`, not only the ones
/// listed here.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/l10n/gen/app_localizations_ur.dart';

const _counts = [0, 1, 2, 3, 11, 100];

void main() {
  final l10n = AppLocalizationsUr();

  /// key -> how the message renders for each of [_counts], in order.
  final table = <String, (String Function(int), List<String>)>{
    'todayTaskCount': (
      l10n.todayTaskCount,
      ['0 کام', '1 کام', '2 کام', '3 کام', '11 کام', '100 کام'],
    ),
    'navInboxCount': (
      l10n.navInboxCount,
      [
        'ان باکس میں 0 کام',
        'ان باکس میں 1 کام',
        'ان باکس میں 2 کام',
        'ان باکس میں 3 کام',
        'ان باکس میں 11 کام',
        'ان باکس میں 100 کام',
      ],
    ),
    'tasklistDueInDays': (
      l10n.tasklistDueInDays,
      [
        '0 دن میں',
        '1 دن میں',
        '2 دن میں',
        '3 دن میں',
        '11 دن میں',
        '100 دن میں',
      ],
    ),
    'tasklistDeleteTitle': (
      l10n.tasklistDeleteTitle,
      [
        '0 کام حذف کریں؟',
        'یہ کام حذف کریں؟',
        '2 کام حذف کریں؟',
        '3 کام حذف کریں؟',
        '11 کام حذف کریں؟',
        '100 کام حذف کریں؟',
      ],
    ),
    'backupKeepNote': (
      l10n.backupKeepNote,
      [
        'TaskFlow سب سے نئے 0 بیک اپ رکھتا ہے۔',
        'TaskFlow سب سے نیا بیک اپ رکھتا ہے۔',
        'TaskFlow سب سے نئے 2 بیک اپ رکھتا ہے۔',
        'TaskFlow سب سے نئے 3 بیک اپ رکھتا ہے۔',
        'TaskFlow سب سے نئے 11 بیک اپ رکھتا ہے۔',
        'TaskFlow سب سے نئے 100 بیک اپ رکھتا ہے۔',
      ],
    ),
    'sizeBytes': (
      l10n.sizeBytes,
      [
        '0 بائٹس',
        '1 بائٹ',
        '2 بائٹس',
        '3 بائٹس',
        '11 بائٹس',
        '100 بائٹس',
      ],
    ),
    'importWarningsCount': (
      l10n.importWarningsCount,
      [
        'کوئی انتباہ نہیں',
        '1 انتباہ',
        '2 انتباہات',
        '3 انتباہات',
        '11 انتباہات',
        '100 انتباہات',
      ],
    ),
    'wellStreakValue': (
      l10n.wellStreakValue,
      [
        'ابھی کوئی نہیں',
        '1 دن',
        '2 دن',
        '3 دن',
        '11 دن',
        '100 دن',
      ],
    ),
    'notesCountTotal': (
      l10n.notesCountTotal,
      ['0 نوٹس', '1 نوٹ', '2 نوٹس', '3 نوٹس', '11 نوٹس', '100 نوٹس'],
    ),
    'habitsSummaryStreaks': (
      l10n.habitsSummaryStreaks,
      [
        '0 فعال سلسلے',
        '1 فعال سلسلہ',
        '2 فعال سلسلے',
        '3 فعال سلسلے',
        '11 فعال سلسلے',
        '100 فعال سلسلے',
      ],
    ),
    'routineShowArchived': (
      l10n.routineShowArchived,
      [
        '0 آرکائیو شدہ چیزیں دکھائیں',
        '1 آرکائیو شدہ چیز دکھائیں',
        '2 آرکائیو شدہ چیزیں دکھائیں',
        '3 آرکائیو شدہ چیزیں دکھائیں',
        '11 آرکائیو شدہ چیزیں دکھائیں',
        '100 آرکائیو شدہ چیزیں دکھائیں',
      ],
    ),
    'ftxCount': (
      l10n.ftxCount,
      [
        '0 لین دین',
        '1 لین دین',
        '2 لین دین',
        '3 لین دین',
        '11 لین دین',
        '100 لین دین',
      ],
    ),
  };

  group('plural keys render for 0, 1, 2, 3, 11 and 100', () {
    table.forEach((key, entry) {
      test(key, () {
        final (render, expected) = entry;
        expect([for (final n in _counts) render(n)], expected);
      });
    });
  });

  group('every plural in app_ur.arb', () {
    final arb = jsonDecode(File('lib/l10n/app_ur.arb').readAsStringSync())
        as Map<String, dynamic>;
    final plurals = <String, List<_Plural>>{};
    arb.forEach((key, value) {
      if (key.startsWith('@') || value is! String) return;
      final found = _pluralsIn(value);
      if (found.isNotEmpty) plurals[key] = found;
    });

    test('there are plurals to check', () {
      expect(plurals.length, greaterThan(100));
    });

    test('use only one, other and explicit counts (Urdu has no more)', () {
      final bad = <String>[];
      plurals.forEach((key, list) {
        for (final p in list) {
          for (final b in p.branches.keys) {
            final ok =
                b == 'one' || b == 'other' || RegExp(r'^=\d+$').hasMatch(b);
            if (!ok) bad.add('$key: $b');
          }
        }
      });
      expect(bad, isEmpty);
    });

    test('have both an other and a one branch', () {
      final bad = <String>[];
      plurals.forEach((key, list) {
        for (final p in list) {
          if (!p.branches.containsKey('other')) bad.add('$key: no other');
          if (!p.branches.containsKey('one')) bad.add('$key: no one');
        }
      });
      expect(bad, isEmpty);
    });

    test('every count reaches a non-empty branch', () {
      final bad = <String>[];
      plurals.forEach((key, list) {
        for (final p in list) {
          for (final n in _counts) {
            final branch = p.branches['=$n'] ??
                (n == 1 ? p.branches['one'] : null) ??
                p.branches['other'];
            if (branch == null || branch.trim().isEmpty) {
              bad.add('$key: ${p.variable} = $n');
            }
          }
        }
      });
      expect(bad, isEmpty);
    });

    test('an other branch that shows the count keeps its placeholder', () {
      // A translation that dropped `{count}` from `other` would print the same
      // text for 2 and for 100.
      final english = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync())
          as Map<String, dynamic>;
      final dropped = <String>[];
      plurals.forEach((key, list) {
        final en = _pluralsIn(english[key] as String);
        for (var i = 0; i < list.length && i < en.length; i++) {
          final otherEn = en[i].branches['other'] ?? '';
          final otherUr = list[i].branches['other'] ?? '';
          final token = '{${list[i].variable}}';
          if (otherEn.contains(token) && !otherUr.contains(token)) {
            dropped.add('$key: ${list[i].variable}');
          }
        }
      });
      expect(dropped, isEmpty);
    });
  });
}

class _Plural {
  _Plural(this.variable, this.branches);

  final String variable;
  final Map<String, String> branches;
}

/// Every `{variable, plural, ...}` in [message], including nested ones.
List<_Plural> _pluralsIn(String message) {
  final out = <_Plural>[];
  final start = RegExp(r'\{\s*([A-Za-z_]\w*)\s*,\s*plural\s*,');
  for (final m in start.allMatches(message)) {
    var i = m.end;
    final branches = <String, String>{};
    // Read "key{...}" pairs until the plural's closing brace.
    while (i < message.length) {
      final ch = message[i];
      if (ch == '}') break;
      if (ch == ' ' || ch == '\n') {
        i++;
        continue;
      }
      final open = message.indexOf('{', i);
      if (open < 0) break;
      final key = message.substring(i, open).trim();
      var d = 1;
      var j = open + 1;
      while (j < message.length && d > 0) {
        if (message[j] == '{') d++;
        if (message[j] == '}') d--;
        j++;
      }
      branches[key] = message.substring(open + 1, j - 1);
      i = j;
    }
    out.add(_Plural(m.group(1)!, branches));
  }
  return out;
}
