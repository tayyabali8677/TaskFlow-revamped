/// Simplified Chinese (P9-T03): the ARB is `app_zh.arb` with `@@locale: zh`
/// (gen-l10n builds `AppLocalizationsZh`, and `locale_support.dart` matches it
/// to the declared `zh-Hans` locale). Chinese has one plural category, so every
/// plural message uses `other` (and `=0` where English reads differently for
/// zero) and the same text must come out for 0, 1, 2, 3, 11 and 100.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/l10n/gen/app_localizations.dart';
import 'package:taskflow/l10n/gen/app_localizations_zh.dart';
import 'package:taskflow/src/l10n/locale_support.dart';

const _counts = [0, 1, 2, 3, 11, 100];

void main() {
  final zh = AppLocalizationsZh();

  test('the Chinese ARB is app_zh.arb with locale zh', () {
    final arb = jsonDecode(File('lib/l10n/app_zh.arb').readAsStringSync())
        as Map<String, dynamic>;
    expect(arb['@@locale'], 'zh');
    expect(zh.localeName, 'zh');
    expect(AppLocalizations.supportedLocales.map((l) => l.languageCode),
        containsAll(['en', 'zh']));
  });

  test('Chinese is selectable and shown as Simplified', () {
    final selectable = selectableLocales();
    final zh = selectable.singleWhere((i) => i.locale.languageCode == 'zh');
    expect(zh.locale.toLanguageTag(), 'zh-Hans');
    expect(zh.nativeName, '简体中文');
    expect(zh.isRtl, isFalse);
    expect(lookupAppLocalizations(const Locale('zh')).appName, 'TaskFlow');
    // A Simplified-script request resolves to the same class.
    expect(lookupAppLocalizations(chineseSimplified).appName, 'TaskFlow');
  });

  test('every Chinese plural uses other only (and =0), never one/two/few/many',
      () {
    final arb = jsonDecode(File('lib/l10n/app_zh.arb').readAsStringSync())
        as Map<String, dynamic>;
    var plurals = 0;
    for (final entry in arb.entries) {
      final value = entry.value;
      if (entry.key.startsWith('@') || value is! String) continue;
      if (!value.contains(', plural,')) continue;
      plurals++;
      expect(value, contains('other{'), reason: entry.key);
      expect(RegExp(r'(?<![A-Za-z])(zero|one|two|few|many)\{').hasMatch(value),
          isFalse,
          reason: '${entry.key} has a category Chinese does not use');
      expect(value.contains('=1{') || value.contains('=2{'), isFalse,
          reason: '${entry.key} has an explicit =1 or =2 branch');
    }
    expect(plurals, greaterThan(200));
  });

  group('plural forms for 0, 1, 2, 3, 11 and 100', () {
    test('todayTaskCount: the same shape at every count', () {
      for (final c in _counts) {
        expect(zh.todayTaskCount(c), '$c 个任务');
      }
    });

    test('navInboxCount and tasklistDueInDays', () {
      for (final c in _counts) {
        expect(zh.navInboxCount(c), '收件箱中有 $c 个任务');
        expect(zh.tasklistDueInDays(c), '$c 天后');
      }
    });

    test('backupAutoLabel nests a plural inside a sentence', () {
      for (final c in _counts) {
        expect(zh.backupAutoLabel(c), '每 $c 天自动备份');
      }
    });

    test('sizeBytes never prints a singular form', () {
      for (final c in _counts) {
        expect(zh.sizeBytes(c), '$c 字节');
      }
    });

    test('importWarningsCount keeps its explicit zero', () {
      expect(zh.importWarningsCount(0), '无警告');
      for (final c in _counts.where((c) => c > 0)) {
        expect(zh.importWarningsCount(c), '$c 条警告');
      }
    });

    test('wellStreakValue keeps its explicit zero', () {
      expect(zh.wellStreakValue(0), '暂无');
      for (final c in _counts.where((c) => c > 0)) {
        expect(zh.wellStreakValue(c), '$c 天');
      }
    });

    test('no count leaves braces or an empty branch behind', () {
      for (final c in _counts) {
        for (final text in [
          zh.todayTaskCount(c),
          zh.navInboxCount(c),
          zh.tasklistDueInDays(c),
          zh.backupAutoLabel(c),
          zh.sizeBytes(c),
          zh.importWarningsCount(c),
          zh.wellStreakValue(c),
        ]) {
          expect(text, isNot(contains('{')));
          expect(text, isNot(contains('}')));
          expect(text.trim(), isNotEmpty);
        }
      }
    });
  });
}
