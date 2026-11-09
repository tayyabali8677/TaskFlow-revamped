/// Locale-aware formatting of numbers, money and dates (P9-T01).
///
/// Everything is a pure function of the locale tag, the value and one flag,
/// and uses integer arithmetic only: money is never a `double`.
library;

import '../value_objects/local_date.dart';
import '../value_objects/money.dart';
import 'locale_data.dart';

/// How a date reads.
enum TfDateStyle {
  /// `09/11/2026` (zh: `2026/11/09`). Day first, as in Pakistan and Spain.
  numeric,

  /// `9 Nov 2026` (zh: `2026年11月9日`).
  medium,

  /// `Monday, 9 November 2026`.
  long,
}

/// Formats for one locale. [nativeDigits] is the S-84 "Number format" setting:
/// off draws Latin digits in every locale; on draws Arabic-Indic digits for
/// Arabic and Extended Arabic-Indic for Urdu (and has no effect elsewhere).
final class TfLocaleFormat {
  TfLocaleFormat(String tag, {this.nativeDigits = false})
      : locale = TfLocaleTag.parse(tag);

  final TfLocaleTag locale;
  final bool nativeDigits;

  TfDigits get _digits => nativeDigits ? locale.nativeDigits : TfDigits.latin;

  TfNumberSymbols get _symbols => _digits == TfDigits.latin
      ? numberSymbols[locale.lang]!
      : arabicNumberSymbols;

  /// ISO weekday (Monday 1 .. Sunday 7) the week starts on.
  int get firstWeekday => locale.firstWeekday;

  /// Replaces ASCII digits in [text] with this locale's numerals.
  String digits(String text) => localizeDigits(text, _digits);

  /// An integer with grouping: `1,234,567`, Spanish `1.234.567`.
  String formatInt(int value) {
    final negative = value < 0;
    final body = _group(value.abs().toString());
    return digits(_signed(body, negative));
  }

  /// A fixed-point number held as scaled integer [units] with [decimals]
  /// fraction digits: `formatFixed(125050, 2)` is `1,250.50`.
  String formatFixed(int units, int decimals) {
    var factor = 1;
    for (var i = 0; i < decimals; i++) {
      factor *= 10;
    }
    final magnitude = units.abs();
    final whole = _group('${magnitude ~/ factor}');
    final frac = decimals == 0
        ? ''
        : '${_symbols.decimal}'
            '${(magnitude % factor).toString().padLeft(decimals, '0')}';
    return digits(_signed('$whole$frac', units < 0));
  }

  /// [money] with its symbol in this locale's position, e.g. `$1,250.00`,
  /// `1.250,00 US$`, `¥1,250.00`. A no-break space separates symbol and
  /// digits where there is one, so a line break cannot split them.
  String formatMoney(Money money) {
    final currency = money.currency;
    final style = currencyStyles[locale.lang]?[currency.code];
    final symbol = style?.symbol ?? currency.symbol;
    final after = style?.after ??
        (currency.symbolAfterAmount || defaultSymbolAfter(locale.lang));
    final sep = symbolSpaced(locale.lang, symbol) ? ' ' : '';
    final amount = formatFixed(money.minorUnits.abs(), currency.decimals);
    final body = after ? '$amount$sep$symbol' : '$symbol$sep$amount';
    return _signed(body, money.minorUnits < 0, localize: false);
  }

  /// A date in [style]. Digits follow [nativeDigits].
  String formatDate(LocalDate date, {TfDateStyle style = TfDateStyle.medium}) {
    final lang = locale.lang;
    final d = date.day;
    final m = date.month;
    final y = date.year;
    String two(int n) => n.toString().padLeft(2, '0');
    final month = monthNames[lang]![m - 1];
    final shortMonth = (shortMonthNames[lang] ?? monthNames[lang]!)[m - 1];
    final weekday = weekdayNames[lang]![date.weekday - 1];
    final text = switch (style) {
      TfDateStyle.numeric =>
        lang == TfLang.zh ? '$y/${two(m)}/${two(d)}' : '${two(d)}/${two(m)}/$y',
      TfDateStyle.medium => switch (lang) {
          TfLang.zh => '$y年$m月$d日',
          _ => '$d $shortMonth $y',
        },
      TfDateStyle.long => switch (lang) {
          TfLang.en => '$weekday, $d $month $y',
          TfLang.zh => '$y年$m月$d日$weekday',
          TfLang.es => '$weekday, $d de $month de $y',
          TfLang.ur || TfLang.ar => '$weekday، $d $month $y',
        },
    };
    return digits(text);
  }

  /// Name of ISO [weekday] (1 Monday .. 7 Sunday).
  String weekdayName(int weekday) => weekdayNames[locale.lang]![weekday - 1];

  /// The seven ISO weekdays in the order a week grid shows them for this
  /// locale, starting at [firstWeekday].
  List<int> get weekdayOrder =>
      [for (var i = 0; i < 7; i++) (firstWeekday - 1 + i) % 7 + 1];

  String _group(String digitsOnly) {
    final s = _symbols;
    final n = digitsOnly.length;
    if (n < 3 + s.minGroupingDigits) return digitsOnly;
    final out = StringBuffer();
    for (var i = 0; i < n; i++) {
      if (i > 0 && (n - i) % 3 == 0) out.write(s.group);
      out.write(digitsOnly[i]);
    }
    return out.toString();
  }

  /// A leading minus. In right-to-left locales it is preceded by a left-to-
  /// right mark so the bidi algorithm cannot move it to the wrong end.
  String _signed(String body, bool negative, {bool localize = true}) {
    if (!negative) return localize ? body : digits(body);
    final mark = locale.isRtl ? '‎' : '';
    final signed = '$mark-$body';
    return localize ? signed : digits(signed);
  }
}

/// Replaces ASCII digits in [text] with the numerals of [system].
String localizeDigits(String text, TfDigits system) {
  if (system == TfDigits.latin) return text;
  final base = system == TfDigits.arabicIndic ? 0x0660 : 0x06F0;
  final out = StringBuffer();
  for (final unit in text.runes) {
    out.writeCharCode(
      unit >= 0x30 && unit <= 0x39 ? base + (unit - 0x30) : unit,
    );
  }
  return out.toString();
}
