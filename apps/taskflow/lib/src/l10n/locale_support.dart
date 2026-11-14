/// The five languages TaskFlow ships (decision D-01) and which of them a
/// person may choose today.
///
/// A locale is *declared* here the moment it is planned, but it is
/// *selectable* only when its ARB is complete: `flutter gen-l10n` lists a
/// locale in [AppLocalizations.supportedLocales] only when an `app_<locale>.arb`
/// exists, and `tool/l10n_check.dart` (run in CI) fails an ARB that is missing
/// keys, so "an ARB exists" means "an ARB is complete". Until the Urdu,
/// Chinese, Arabic and Spanish ARBs land (P9-T03) the language selector offers
/// English only; adding an ARB makes its language appear with no edit here.
library;

import 'dart:ui' show Locale, TextDirection;

import '../../l10n/gen/app_localizations.dart';

/// One declared language.
final class TfLocaleInfo {
  const TfLocaleInfo(this.locale, this.nativeName, this.direction);

  final Locale locale;

  /// The language's name in itself, as the selector shows it. Never
  /// translated: a person who cannot read the current language must still
  /// find their own.
  final String nativeName;

  final TextDirection direction;

  bool get isRtl => direction == TextDirection.rtl;
}

/// The Chinese locale is Simplified (D-01); the script is explicit so Flutter
/// never picks Traditional by region.
const Locale chineseSimplified = Locale.fromSubtags(
  languageCode: 'zh',
  scriptCode: 'Hans',
);

/// Every language the app is planned for, in selector order.
const List<TfLocaleInfo> declaredLocales = [
  TfLocaleInfo(Locale('en'), 'English', TextDirection.ltr),
  TfLocaleInfo(Locale('ur'), 'اردو', TextDirection.rtl),
  TfLocaleInfo(chineseSimplified, '简体中文', TextDirection.ltr),
  TfLocaleInfo(Locale('ar'), 'العربية', TextDirection.rtl),
  TfLocaleInfo(Locale('es'), 'Español', TextDirection.ltr),
];

/// The declared languages whose ARB is present, for the language selector.
///
/// [complete] defaults to what the generated localisations support; tests pass
/// their own list.
List<TfLocaleInfo> selectableLocales([Iterable<Locale>? complete]) {
  final have = (complete ?? AppLocalizations.supportedLocales).toList();
  bool covered(Locale l) => have.any(
        (h) =>
            h.languageCode == l.languageCode &&
            (h.scriptCode == null ||
                l.scriptCode == null ||
                h.scriptCode == l.scriptCode),
      );
  return [
    for (final info in declaredLocales)
      if (covered(info.locale)) info,
  ];
}

/// Whether [locale] reads right to left (Urdu, Arabic).
bool isRtlLocale(Locale locale) => declaredLocales.any(
      (i) => i.locale.languageCode == locale.languageCode && i.isRtl,
    );

/// The stored form of a language choice: the BCP 47 tag (`en`, `zh-Hans`),
/// or null for "follow the system".
String? languageTagOf(Locale? locale) => locale?.toLanguageTag();

/// The selectable locale a stored [tag] names, or null (system) for a
/// missing, unknown or not-selectable value, so a damaged or stale preference
/// never leaves the app in a language it has no strings for.
Locale? declaredLocaleForTag(String? tag, [Iterable<Locale>? complete]) {
  if (tag == null) return null;
  for (final info in selectableLocales(complete)) {
    if (info.locale.toLanguageTag() == tag) return info.locale;
  }
  return null;
}

/// The language the app uses when the person has not chosen one (P9-L3): the
/// first of the device's preferred [device] locales that a selectable
/// language covers, else English. `zh_CN`, `zh-Hans`, `zh-SG` and also
/// `zh-Hant` resolve to Simplified Chinese (the only Chinese shipped, D-01);
/// `ar_EG` to Arabic; `es_MX` to Spanish; `ur_PK` to Urdu; anything else to
/// English.
Locale resolveSystemLocale(
  Iterable<Locale>? device, [
  Iterable<Locale>? complete,
]) {
  final selectable = selectableLocales(complete);
  for (final wanted in device ?? const <Locale>[]) {
    for (final info in selectable) {
      if (info.locale.languageCode == wanted.languageCode) return info.locale;
    }
  }
  return const Locale('en');
}

/// The name of [locale] in itself, for the selector; the language code when it
/// is not a declared one.
String nativeNameOf(Locale locale) {
  for (final info in declaredLocales) {
    if (info.locale.languageCode == locale.languageCode) {
      return info.nativeName;
    }
  }
  return locale.languageCode;
}

/// Whether [locale] has numerals of its own for the Number format setting
/// (Arabic and Urdu); the other languages always draw Western digits.
bool hasNativeDigits(Locale locale) =>
    locale.languageCode == 'ar' || locale.languageCode == 'ur';
