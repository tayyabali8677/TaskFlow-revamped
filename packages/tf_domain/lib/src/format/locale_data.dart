/// Locale conventions for the five shipped languages (D-01): English, Urdu,
/// Chinese (Simplified), Arabic and Spanish.
///
/// Pure Dart and table driven on purpose. `tf_domain` takes no `intl`
/// dependency: `intl` needs per-locale date data loaded asynchronously before
/// any non-English format works, which makes a pure function impossible, and
/// the values below are the small, stable subset the app shows. The tables
/// follow CLDR for each language's likely region (en-US, ur-PK, zh-CN, ar-EG,
/// es-ES) except where a comment says otherwise.
library;

/// The languages this app formats for. Anything else falls back to [en].
enum TfLang { en, ur, zh, ar, es }

/// Which numerals a locale draws.
enum TfDigits { latin, arabicIndic, extendedArabicIndic }

/// A parsed language tag: language plus optional region, e.g. `ar-SA`.
final class TfLocaleTag {
  const TfLocaleTag(this.lang, this.region);

  /// Parses `en`, `ur_PK`, `zh-Hans-CN`, `ar-SA`. Unknown languages become
  /// [TfLang.en] so a formatter never throws on a locale it was not given.
  factory TfLocaleTag.parse(String tag) {
    final parts = tag.replaceAll('_', '-').split('-');
    final code = parts.first.toLowerCase();
    final lang = TfLang.values.firstWhere(
      (l) => l.name == code,
      orElse: () => TfLang.en,
    );
    String? region;
    for (final p in parts.skip(1)) {
      if (p.length == 2) region = p.toUpperCase();
    }
    return TfLocaleTag(lang, region);
  }

  final TfLang lang;
  final String? region;

  bool get isRtl => lang == TfLang.ur || lang == TfLang.ar;

  /// The region used for week-start data: the explicit one, else the
  /// language's likely region.
  String get effectiveRegion =>
      region ??
      switch (lang) {
        TfLang.en => 'US',
        TfLang.ur => 'PK',
        TfLang.zh => 'CN',
        TfLang.ar => 'EG',
        TfLang.es => 'ES',
      };

  /// ISO weekday (Monday 1 .. Sunday 7) the week starts on, from CLDR
  /// `weekData/firstDay`.
  int get firstWeekday {
    final r = effectiveRegion;
    if (_sundayRegions.contains(r)) return 7;
    if (_saturdayRegions.contains(r)) return 6;
    return 1;
  }

  /// The numerals this locale uses when the user asks for native digits
  /// (S-84 "Number format"). English, Chinese and Spanish have no other
  /// everyday numerals, so they stay Latin.
  TfDigits get nativeDigits => switch (lang) {
        TfLang.ar => TfDigits.arabicIndic,
        TfLang.ur => TfDigits.extendedArabicIndic,
        _ => TfDigits.latin,
      };

  @override
  String toString() => region == null ? lang.name : '${lang.name}-$region';
}

const _sundayRegions = {
  'US', 'CA', 'MX', 'BR', 'IN', 'PK', 'CN', 'JP', 'KR', 'TW', 'HK', 'SA', //
  'IL', 'PH', 'TH', 'ZA', 'AU', 'PE', 'CO', 'VE',
};
const _saturdayRegions = {
  'EG',
  'AE',
  'IQ',
  'SY',
  'DZ',
  'LY',
  'JO',
  'QA',
  'KW',
  'BH',
  'OM',
  'SD',
  'AF',
};

/// Separators and grouping for a language.
final class TfNumberSymbols {
  const TfNumberSymbols({
    required this.group,
    required this.decimal,
    this.minGroupingDigits = 1,
  });

  final String group;
  final String decimal;

  /// CLDR `minimumGroupingDigits`. Spanish is 2: 1250 is "1250", 12500 is
  /// "12.500".
  final int minGroupingDigits;
}

const numberSymbols = <TfLang, TfNumberSymbols>{
  TfLang.en: TfNumberSymbols(group: ',', decimal: '.'),
  TfLang.ur: TfNumberSymbols(group: ',', decimal: '.'),
  TfLang.zh: TfNumberSymbols(group: ',', decimal: '.'),
  TfLang.ar: TfNumberSymbols(group: ',', decimal: '.'),
  TfLang.es: TfNumberSymbols(group: '.', decimal: ',', minGroupingDigits: 2),
};

/// Separators used when native digits are on: the Arabic ones.
const arabicNumberSymbols = TfNumberSymbols(group: '٬', decimal: '٫');

/// Where a currency symbol sits and what it reads, per language.
final class TfCurrencyStyle {
  const TfCurrencyStyle(this.symbol, {this.after = false});
  final String symbol;
  final bool after;
}

/// Currencies with a table entry; anything else falls back to the
/// `Currency.symbol` with the language's default position.
const currencyStyles = <TfLang, Map<String, TfCurrencyStyle>>{
  TfLang.en: {
    'PKR': TfCurrencyStyle('₨'),
    'CNY': TfCurrencyStyle('CN¥'),
    'USD': TfCurrencyStyle(r'$'),
  },
  TfLang.ur: {
    'PKR': TfCurrencyStyle('₨'),
    'CNY': TfCurrencyStyle('CN¥'),
    'USD': TfCurrencyStyle(r'US$'),
  },
  TfLang.zh: {
    'PKR': TfCurrencyStyle('₨'),
    'CNY': TfCurrencyStyle('¥'),
    'USD': TfCurrencyStyle(r'US$'),
  },
  TfLang.ar: {
    'PKR': TfCurrencyStyle('PKR', after: true),
    'CNY': TfCurrencyStyle('CN¥', after: true),
    'USD': TfCurrencyStyle(r'US$', after: true),
  },
  TfLang.es: {
    'PKR': TfCurrencyStyle('PKR', after: true),
    'CNY': TfCurrencyStyle('CNY', after: true),
    'USD': TfCurrencyStyle(r'US$', after: true),
  },
};

/// Whether the language puts an unlisted currency's symbol after the amount.
bool defaultSymbolAfter(TfLang lang) => lang == TfLang.ar || lang == TfLang.es;

/// Whether the symbol is separated from the digits by a no-break space.
/// English and Chinese attach `$`, `¥`, `CN¥` and `US$` directly; every other
/// symbol, and every symbol in the other languages, gets a space.
bool symbolSpaced(TfLang lang, String symbol) {
  if (lang == TfLang.en || lang == TfLang.zh) {
    return !{r'$', '¥', 'CN¥', r'US$'}.contains(symbol);
  }
  return true;
}

/// Month names, January first.
const monthNames = <TfLang, List<String>>{
  TfLang.en: [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', //
    'August', 'September', 'October', 'November', 'December',
  ],
  TfLang.ur: [
    'جنوری', 'فروری', 'مارچ', 'اپریل', 'مئی', 'جون', 'جولائی', 'اگست', //
    'ستمبر', 'اکتوبر', 'نومبر', 'دسمبر',
  ],
  TfLang.zh: [
    '一月', '二月', '三月', '四月', '五月', '六月', '七月', '八月', '九月', '十月', //
    '十一月', '十二月',
  ],
  TfLang.ar: [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', //
    'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ],
  TfLang.es: [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', //
    'septiembre', 'octubre', 'noviembre', 'diciembre',
  ],
};

/// Abbreviated month names where the language has an everyday abbreviation.
/// Urdu, Arabic and Chinese use the full form (see [monthNames]).
const shortMonthNames = <TfLang, List<String>>{
  TfLang.en: [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', //
    'Nov', 'Dec',
  ],
  TfLang.es: [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sept', 'oct', //
    'nov', 'dic',
  ],
};

/// Weekday names, Monday first (ISO order).
const weekdayNames = <TfLang, List<String>>{
  TfLang.en: [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', //
    'Sunday',
  ],
  TfLang.ur: ['پیر', 'منگل', 'بدھ', 'جمعرات', 'جمعہ', 'ہفتہ', 'اتوار'],
  TfLang.zh: [
    '星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日', //
  ],
  TfLang.ar: [
    'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد', //
  ],
  TfLang.es: [
    'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo', //
  ],
};
