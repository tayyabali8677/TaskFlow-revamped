import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/l10n/locale_support.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  test('the five locales of D-01 are declared, Chinese as Simplified', () {
    expect(
      declaredLocales.map((i) => i.locale.toLanguageTag()),
      ['en', 'ur', 'zh-Hans', 'ar', 'es'],
    );
  });

  test('the selector lists only locales with an ARB (English and Urdu)', () {
    expect(
      selectableLocales().map((i) => i.locale.languageCode),
      ['en', 'ur'],
    );
  });

  test('a completed ARB makes its language selectable, in declared order', () {
    expect(
      selectableLocales(const [Locale('es'), Locale('en'), Locale('ar')])
          .map((i) => i.locale.languageCode),
      ['en', 'ar', 'es'],
    );
    // gen-l10n reports Chinese with its script.
    expect(
      selectableLocales([const Locale('en'), chineseSimplified])
          .map((i) => i.nativeName),
      ['English', '简体中文'],
    );
  });

  test('Urdu is selectable by its own name and reads right to left', () {
    final ur = selectableLocales().singleWhere(
      (i) => i.locale.languageCode == 'ur',
    );
    expect(ur.nativeName, 'اردو');
    expect(ur.isRtl, isTrue);
    expect(isRtlLocale(const Locale('ur', 'PK')), isTrue);
  });

  test('direction matches the formatting layer in tf_domain', () {
    for (final info in declaredLocales) {
      expect(
        info.isRtl,
        TfLocaleTag.parse(info.locale.toLanguageTag()).isRtl,
        reason: info.nativeName,
      );
      expect(isRtlLocale(info.locale), info.isRtl);
    }
  });
}
