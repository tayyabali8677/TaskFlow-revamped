/// The language preference (S-84, P9-T03): stored per device, applied at once,
/// resolved from the system when unset, and the source of the collator and the
/// number format.
library;

import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/l10n/gen/app_localizations.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/locale_providers.dart';
import 'package:taskflow/src/l10n/locale_support.dart';

import 'appearance_providers_test.dart' show FlakyStore;

ProviderContainer _container(
  FlakyStore store, {
  List<Locale> system = const [Locale('en', 'US')],
}) {
  final c = ProviderContainer(
    overrides: [
      preferenceStoreProvider.overrideWith((ref) async => store),
      systemLocalesProvider.overrideWithValue(system),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('system default resolution', () {
    Locale resolve(List<Locale> device) => resolveSystemLocale(device);

    test('Chinese from zh_CN, zh-Hans and the other zh tags', () {
      expect(resolve([const Locale('zh', 'CN')]), chineseSimplified);
      expect(resolve([chineseSimplified]), chineseSimplified);
      expect(
        resolve([
          const Locale.fromSubtags(
              languageCode: 'zh', scriptCode: 'Hans', countryCode: 'SG')
        ]),
        chineseSimplified,
      );
      expect(resolve([const Locale('zh', 'TW')]), chineseSimplified);
    });

    test('Arabic, Urdu and Spanish by language, any region', () {
      expect(resolve([const Locale('ar')]), const Locale('ar'));
      expect(resolve([const Locale('ar', 'EG')]), const Locale('ar'));
      expect(resolve([const Locale('ur', 'PK')]), const Locale('ur'));
      expect(resolve([const Locale('es', 'MX')]), const Locale('es'));
      expect(resolve([const Locale('en', 'GB')]), const Locale('en'));
    });

    test('unknown languages fall back to English, not the first ARB', () {
      expect(resolve([const Locale('fr', 'FR')]), const Locale('en'));
      expect(resolve([const Locale('de'), const Locale('ja')]),
          const Locale('en'));
      expect(resolve(const []), const Locale('en'));
      expect(resolveSystemLocale(null), const Locale('en'));
    });

    test('the first preferred language we cover wins', () {
      expect(
        resolve(
            [const Locale('fr'), const Locale('es', 'ES'), const Locale('ar')]),
        const Locale('es'),
      );
    });

    test('a language without an ARB is never resolved to', () {
      // Only English and Spanish complete: Arabic on the device is English.
      expect(
        resolveSystemLocale(
          [const Locale('ar')],
          [const Locale('en'), const Locale('es')],
        ),
        const Locale('en'),
      );
    });
  });

  group('selector contents', () {
    test('lists exactly the locales that have an ARB, in declared order', () {
      final listed = selectableLocales().map((i) => i.locale.languageCode);
      final withArb =
          AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet();
      expect(listed.toSet(), withArb);
      expect(listed.toList(), ['en', 'ur', 'zh', 'ar', 'es']);
    });

    test('a language appears only when its ARB does', () {
      expect(
        selectableLocales([const Locale('en'), const Locale('ur')])
            .map((i) => i.nativeName),
        ['English', 'اردو'],
      );
    });

    test('stored tags map back to selectable locales only', () {
      expect(declaredLocaleForTag('zh-Hans'), chineseSimplified);
      expect(declaredLocaleForTag('ur'), const Locale('ur'));
      expect(declaredLocaleForTag('fr'), isNull);
      expect(declaredLocaleForTag('zh-Hant'), isNull);
      expect(declaredLocaleForTag(null), isNull);
      expect(declaredLocaleForTag('ur', [const Locale('en')]), isNull);
      expect(languageTagOf(chineseSimplified), 'zh-Hans');
    });
  });

  group('the preference', () {
    test('follows the system until a language is chosen', () {
      final c = _container(FlakyStore(), system: [const Locale('es', 'ES')]);
      expect(c.read(languageProvider), LanguageSettings.defaults);
      expect(c.read(activeLocaleProvider), const Locale('es'));
    });

    test('a choice shows at once and is stored', () async {
      final store = FlakyStore();
      final c = _container(store);
      final controller = c.read(languageProvider.notifier);

      final pending = controller.setLocale(const Locale('ur'));
      expect(c.read(activeLocaleProvider), const Locale('ur'));
      await pending;
      expect(store.values[LanguageKeys.language], 'ur');

      await controller.setLocale(chineseSimplified);
      expect(c.read(activeLocaleProvider), chineseSimplified);
      expect(store.values[LanguageKeys.language], 'zh-Hans');
    });

    test('choosing the system forgets the stored choice', () async {
      final store = FlakyStore()..values[LanguageKeys.language] = 'ar';
      final c = _container(store, system: [const Locale('es')]);
      await c.read(languageLoadProvider.future);
      expect(c.read(activeLocaleProvider), const Locale('ar'));

      await c.read(languageProvider.notifier).setLocale(null);
      expect(store.values.containsKey(LanguageKeys.language), isFalse);
      expect(c.read(activeLocaleProvider), const Locale('es'));
    });

    test('persists: a new container reads the stored language', () async {
      final store = FlakyStore();
      final first = _container(store);
      await first.read(languageProvider.notifier).setLocale(const Locale('ar'));
      await first
          .read(languageProvider.notifier)
          .setNumberFormat(NumberFormatChoice.native);

      final second = _container(store);
      expect(second.read(activeLocaleProvider), const Locale('en'));
      await second.read(languageLoadProvider.future);
      expect(second.read(activeLocaleProvider), const Locale('ar'));
      expect(
        second.read(languageProvider).numberFormat,
        NumberFormatChoice.native,
      );
    });

    test('a damaged or unknown stored value falls back to the defaults',
        () async {
      final store = FlakyStore()
        ..values[LanguageKeys.language] = 'tlh'
        ..values[LanguageKeys.digits] = 'klingon';
      final c = _container(store);
      await c.read(languageLoadProvider.future);
      expect(c.read(languageProvider), LanguageSettings.defaults);
    });

    test('a failed write puts the old choice back', () async {
      final store = FlakyStore();
      final c = _container(store);
      final controller = c.read(languageProvider.notifier);
      await controller.setLocale(const Locale('es'));
      store.failWrites = true;
      await expectLater(
        controller.setLocale(const Locale('ur')),
        throwsStateError,
      );
      expect(c.read(languageProvider).locale, const Locale('es'));
    });

    test('the stored value never overwrites a change made while loading',
        () async {
      final store = FlakyStore()..values[LanguageKeys.language] = 'ar';
      final c = _container(store);
      final controller = c.read(languageProvider.notifier);
      await controller.setLocale(const Locale('es'));
      await c.read(languageLoadProvider.future);
      expect(c.read(languageProvider).locale, const Locale('es'));
    });
  });

  group('number format preference', () {
    test('defaults to Western digits and is stored under its own key',
        () async {
      final store = FlakyStore();
      final c = _container(store);
      expect(c.read(languageProvider).numberFormat, NumberFormatChoice.western);
      await c
          .read(languageProvider.notifier)
          .setNumberFormat(NumberFormatChoice.native);
      expect(store.values[LanguageKeys.digits], 'native');
    });

    test('drives the format: native digits in Arabic and Urdu only', () async {
      final c = _container(FlakyStore());
      final controller = c.read(languageProvider.notifier);
      await controller.setLocale(const Locale('ar'));
      expect(c.read(localeFormatProvider).formatInt(1234), '1,234');

      await controller.setNumberFormat(NumberFormatChoice.native);
      expect(c.read(localeFormatProvider).formatInt(1234), '١٬٢٣٤');

      await controller.setLocale(const Locale('ur'));
      expect(c.read(localeFormatProvider).formatInt(1234), '۱٬۲۳۴');

      // No native numerals in English, Chinese, Spanish.
      await controller.setLocale(const Locale('es'));
      expect(c.read(localeFormatProvider).formatInt(12345), '12.345');
      await controller.setLocale(const Locale('en'));
      expect(c.read(localeFormatProvider).formatInt(1234), '1,234');
    });
  });

  group('collator', () {
    test('follows the active language', () async {
      final c = _container(FlakyStore());
      final controller = c.read(languageProvider.notifier);

      // English: root order puts n-tilde with n (accents ignored).
      expect(c.read(textCollatorProvider).languageCode, 'en');

      await controller.setLocale(const Locale('es'));
      final es = c.read(textCollatorProvider);
      expect(es.languageCode, 'es');
      // Spanish: n-tilde is a letter between n and o.
      expect(es.compare('ñu', 'nube') > 0, isTrue);
      expect(es.compare('ñu', 'oso') < 0, isTrue);

      await controller.setLocale(chineseSimplified);
      expect(c.read(textCollatorProvider).languageCode, 'zh');
    });
  });
}
