/// The language and number-format choices of this device (S-84, P9-T03).
///
/// Stored like the appearance choices, in `device_preferences` through the
/// `PreferenceStore`: per install, never synced. The controller holds the
/// value in memory (the app root watches it, so a change shows at once, with
/// no restart) and persists behind it; the stored value never overwrites a
/// change made while it was loading, and a failed write puts the old value
/// back. Until the stored value arrives the app follows the system language.
library;

import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../l10n/locale_support.dart';
import 'data_providers.dart' show preferenceStoreProvider;

/// Preference keys of the language settings.
abstract final class LanguageKeys {
  static const language = 'language.locale';
  static const digits = 'language.numberFormat';

  /// The first day of the week (P16).
  static const weekStart = 'language.weekStart';
  static const all = [language, digits, weekStart];
}

/// The first day of the week (P16, S-84 "Language and region"): the day the
/// language starts its week on (CLDR, `TfLocaleFormat.firstWeekday`), or a
/// fixed day. Calendar week and month, the year heatmap, the week views and
/// the weekday charts all read it through `weekStartProvider`.
enum WeekStartChoice { language, monday, sunday, saturday }

/// How figures are written (S-84 "Number format").
enum NumberFormatChoice {
  /// 1,234.56 in every language.
  western,

  /// Arabic-Indic digits where the language has them (Arabic, Urdu).
  native,
}

/// The saved language choice. [locale] null follows the system.
final class LanguageSettings {
  const LanguageSettings({
    this.locale,
    this.numberFormat = NumberFormatChoice.western,
    this.weekStart = WeekStartChoice.language,
  });

  static const LanguageSettings defaults = LanguageSettings();

  final Locale? locale;
  final NumberFormatChoice numberFormat;
  final WeekStartChoice weekStart;

  bool get followsSystem => locale == null;

  @override
  bool operator ==(Object other) =>
      other is LanguageSettings &&
      other.locale == locale &&
      other.numberFormat == numberFormat &&
      other.weekStart == weekStart;

  @override
  int get hashCode => Object.hash(locale, numberFormat, weekStart);
}

class LanguageController extends Notifier<LanguageSettings> {
  final Set<String> _touched = {};

  @override
  LanguageSettings build() => LanguageSettings.defaults;

  void hydrate(LanguageSettings stored) {
    state = LanguageSettings(
      locale: _touched.contains(LanguageKeys.language)
          ? state.locale
          : stored.locale,
      numberFormat: _touched.contains(LanguageKeys.digits)
          ? state.numberFormat
          : stored.numberFormat,
      weekStart: _touched.contains(LanguageKeys.weekStart)
          ? state.weekStart
          : stored.weekStart,
    );
  }

  Future<void> _change(
    LanguageSettings next,
    Map<String, String?> writes,
  ) async {
    final before = state;
    _touched.addAll(writes.keys);
    state = next;
    try {
      final store = await ref.read(preferenceStoreProvider.future);
      for (final e in writes.entries) {
        final value = e.value;
        if (value == null) {
          await store.remove(e.key);
        } else {
          await store.set(e.key, value);
        }
      }
    } catch (_) {
      state = before;
      rethrow;
    }
  }

  /// [locale] null follows the system (the stored choice is forgotten).
  Future<void> setLocale(Locale? locale) => _change(
        LanguageSettings(
          locale: locale,
          numberFormat: state.numberFormat,
          weekStart: state.weekStart,
        ),
        {LanguageKeys.language: languageTagOf(locale)},
      );

  Future<void> setNumberFormat(NumberFormatChoice choice) => _change(
        LanguageSettings(
          locale: state.locale,
          numberFormat: choice,
          weekStart: state.weekStart,
        ),
        {LanguageKeys.digits: choice.name},
      );

  /// [WeekStartChoice.language] forgets the stored choice.
  Future<void> setWeekStart(WeekStartChoice choice) => _change(
        LanguageSettings(
          locale: state.locale,
          numberFormat: state.numberFormat,
          weekStart: choice,
        ),
        {
          LanguageKeys.weekStart:
              choice == WeekStartChoice.language ? null : choice.name,
        },
      );
}

final languageProvider = NotifierProvider<LanguageController, LanguageSettings>(
  LanguageController.new,
);

/// Reads the stored choices once. A missing, damaged or no-longer-selectable
/// value means the defaults.
final languageLoadProvider = FutureProvider<void>((ref) async {
  final store = await ref.watch(preferenceStoreProvider.future);
  final tag = await store.get(LanguageKeys.language);
  final digits = await store.get(LanguageKeys.digits);
  final week = await store.get(LanguageKeys.weekStart);
  ref.read(languageProvider.notifier).hydrate(
        LanguageSettings(
          locale: declaredLocaleForTag(tag),
          numberFormat: NumberFormatChoice.values.asNameMap()[digits] ??
              NumberFormatChoice.western,
          weekStart: WeekStartChoice.values.asNameMap()[week] ??
              WeekStartChoice.language,
        ),
      );
}, retry: (_, __) => null);

/// The device's preferred locales; overridable in tests.
final systemLocalesProvider = Provider<List<Locale>>(
  (ref) => PlatformDispatcher.instance.locales,
);

/// The locale the app runs in: the chosen one, else what the system resolves
/// to. Never null.
final activeLocaleProvider = Provider<Locale>((ref) {
  final chosen = ref.watch(languageProvider).locale;
  return chosen ?? resolveSystemLocale(ref.watch(systemLocalesProvider));
});

/// The collator of the active language, for by-title sorts (P9-S5).
final textCollatorProvider = Provider<TextCollator>(
  (ref) =>
      TextCollator.forLanguage(ref.watch(activeLocaleProvider).languageCode),
);

/// The number, money and date formats of the active language and number
/// format.
final localeFormatProvider = Provider<TfLocaleFormat>((ref) {
  final locale = ref.watch(activeLocaleProvider);
  final digits = ref.watch(languageProvider).numberFormat;
  return TfLocaleFormat(
    locale.toLanguageTag(),
    nativeDigits: digits == NumberFormatChoice.native,
  );
});
