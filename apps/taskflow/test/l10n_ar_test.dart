import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/l10n/gen/app_localizations_ar.dart';
import 'package:taskflow/src/l10n/locale_support.dart';

/// Arabic (P9-T03): the six CLDR plural forms and the file's basic shape.
/// The ARB itself is machine translated and unreviewed (D-02), see
/// `docs/i18n/review-ar.md`.
void main() {
  final ar = AppLocalizationsAr();

  test('Arabic is complete, right to left and selectable', () {
    expect(ar.localeName, 'ar');
    expect(ar.appName, 'TaskFlow');
    expect(isRtlLocale(const Locale('ar')), isTrue);
    expect(
      selectableLocales().map((i) => i.locale.languageCode),
      contains('ar'),
    );
    final arb = jsonDecode(File('lib/l10n/app_ar.arb').readAsStringSync())
        as Map<String, dynamic>;
    expect(arb['@@locale'], 'ar');
  });

  group('plural forms for counts 0, 1, 2, 3, 11 and 100', () {
    // CLDR for Arabic: 0 is `zero`, 1 `one`, 2 `two`, 3..10 `few`,
    // 11..99 `many`, 100 and up `other`. The messages give no `zero` branch,
    // so 0 reads as `other`.
    test('todayTaskCount', () {
      expect(ar.todayTaskCount(0), '0 مهمة');
      expect(ar.todayTaskCount(1), 'مهمة واحدة');
      expect(ar.todayTaskCount(2), 'مهمتان');
      expect(ar.todayTaskCount(3), '3 مهام');
      expect(ar.todayTaskCount(11), '11 مهمة');
      expect(ar.todayTaskCount(100), '100 مهمة');
    });

    test('navInboxCount (placeholder kept inside each branch)', () {
      expect(ar.navInboxCount(0), '0 مهمة في صندوق الوارد');
      expect(ar.navInboxCount(1), 'مهمة واحدة في صندوق الوارد');
      expect(ar.navInboxCount(2), 'مهمتان في صندوق الوارد');
      expect(ar.navInboxCount(3), '3 مهام في صندوق الوارد');
      expect(ar.navInboxCount(11), '11 مهمة في صندوق الوارد');
      expect(ar.navInboxCount(100), '100 مهمة في صندوق الوارد');
    });

    test('sizeBytes (English used =1, Arabic uses one)', () {
      expect(ar.sizeBytes(0), '0 بايت');
      expect(ar.sizeBytes(1), 'بايت واحد');
      expect(ar.sizeBytes(2), 'بايتان');
      expect(ar.sizeBytes(3), '3 بايتات');
      expect(ar.sizeBytes(11), '11 بايتًا');
      expect(ar.sizeBytes(100), '100 بايت');
    });

    test('importWarningsCount keeps its explicit zero', () {
      expect(ar.importWarningsCount(0), 'لا توجد تحذيرات');
      expect(ar.importWarningsCount(1), 'تحذير واحد');
      expect(ar.importWarningsCount(2), 'تحذيران');
      expect(ar.importWarningsCount(3), '3 تحذيرات');
      expect(ar.importWarningsCount(11), '11 تحذيرًا');
      expect(ar.importWarningsCount(100), '100 تحذير');
    });

    test('a plural inside a sentence (backupAutoLabel)', () {
      expect(ar.backupAutoLabel(1), 'نسخ احتياطي تلقائي كل يوم');
      expect(ar.backupAutoLabel(2), 'نسخ احتياطي تلقائي كل يومين');
      expect(ar.backupAutoLabel(3), 'نسخ احتياطي تلقائي كل 3 أيام');
      expect(ar.backupAutoLabel(11), 'نسخ احتياطي تلقائي كل 11 يومًا');
      expect(ar.backupAutoLabel(100), 'نسخ احتياطي تلقائي كل 100 يوم');
    });
  });
}
