// ignore_for_file: prefer_const_constructors
import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

const _nb = ' ';

void main() {
  // 1250.00 and 12,500,050.25 in the three currencies the app ships, across
  // the five languages (D-01). Symbol, position, separators and Spanish's
  // minimum grouping of two digits.
  group('money table', () {
    final small = {
      'USD': Money(125000, Currency.usd),
      'PKR': Money(125000, Currency.pkr),
      'CNY': Money(125000, Currency.cny),
    };
    final big = {
      'USD': Money(1250005025, Currency.usd),
      'PKR': Money(1250005025, Currency.pkr),
      'CNY': Money(1250005025, Currency.cny),
    };
    final expectedSmall = <String, Map<String, String>>{
      'en': {
        'USD': r'$1,250.00',
        'PKR': '₨${_nb}1,250.00',
        'CNY': 'CN¥1,250.00'
      },
      'ur': {
        'USD': 'US\$${_nb}1,250.00',
        'PKR': '₨${_nb}1,250.00',
        'CNY': 'CN¥${_nb}1,250.00',
      },
      'zh': {
        'USD': r'US$1,250.00',
        'PKR': '₨${_nb}1,250.00',
        'CNY': '¥1,250.00',
      },
      'ar': {
        'USD': '1,250.00${_nb}US\$',
        'PKR': '1,250.00${_nb}PKR',
        'CNY': '1,250.00${_nb}CN¥',
      },
      // Spanish groups from five digits: 1250 stays 1250.
      'es': {
        'USD': '1250,00${_nb}US\$',
        'PKR': '1250,00${_nb}PKR',
        'CNY': '1250,00${_nb}CNY',
      },
    };
    for (final lang in expectedSmall.keys) {
      for (final code in ['USD', 'PKR', 'CNY']) {
        test('$lang $code 1250.00', () {
          expect(
            TfLocaleFormat(lang).formatMoney(small[code]!),
            expectedSmall[lang]![code],
          );
        });
      }
    }
    test('large amounts group, Spanish with dots', () {
      expect(TfLocaleFormat('en').formatMoney(big['USD']!), r'$12,500,050.25');
      expect(TfLocaleFormat('zh').formatMoney(big['CNY']!), '¥12,500,050.25');
      expect(
        TfLocaleFormat('es').formatMoney(big['USD']!),
        '12.500.050,25${_nb}US\$',
      );
      expect(
        TfLocaleFormat('ar').formatMoney(big['PKR']!),
        '12,500,050.25${_nb}PKR',
      );
    });
    test('negative amounts: sign leads, RTL gets an LRM', () {
      expect(
        TfLocaleFormat('en').formatMoney(Money(-5050, Currency.usd)),
        r'-$50.50',
      );
      expect(
        TfLocaleFormat('ar').formatMoney(Money(-5050, Currency.usd)),
        '‎-50.50${_nb}US\$',
      );
    });
    test('zero-decimal and unlisted currencies still format', () {
      expect(TfLocaleFormat('en').formatMoney(Money(1500, Currency.jpy)),
          '¥1,500');
    });
    test(
        'native digits: Arabic-Indic for ar, Extended for ur, others keep Latin',
        () {
      final m = Money(125000, Currency.pkr);
      expect(
        TfLocaleFormat('ar', nativeDigits: true).formatMoney(m),
        '١٬٢٥٠٫٠٠${_nb}PKR',
      );
      expect(
        TfLocaleFormat('ur', nativeDigits: true).formatMoney(m),
        '₨${_nb}۱٬۲۵۰٫۰۰',
      );
      expect(
        TfLocaleFormat('es', nativeDigits: true).formatMoney(m),
        '1250,00${_nb}PKR',
      );
    });
    test('native-digit output parses back to the same minor units', () {
      final m = Money(125050, Currency.pkr);
      final text = TfLocaleFormat('ur', nativeDigits: true).formatMoney(m);
      expect(Money.parse(text, Currency.pkr), m);
    });
  });

  group('numbers', () {
    test('formatInt and formatFixed', () {
      expect(TfLocaleFormat('en').formatInt(1234567), '1,234,567');
      expect(TfLocaleFormat('es').formatInt(1234567), '1.234.567');
      expect(TfLocaleFormat('es').formatInt(9999), '9999');
      expect(TfLocaleFormat('en').formatFixed(-125, 2), '-1.25');
      expect(TfLocaleFormat('es').formatFixed(125, 2), '1,25');
      expect(TfLocaleFormat('en').formatFixed(7, 3), '0.007');
    });
  });

  group('week start', () {
    test('by language default and region', () {
      expect(TfLocaleFormat('en').firstWeekday, 7);
      expect(TfLocaleFormat('en-GB').firstWeekday, 1);
      expect(TfLocaleFormat('ur').firstWeekday, 7);
      expect(TfLocaleFormat('zh-Hans').firstWeekday, 7);
      expect(TfLocaleFormat('ar').firstWeekday, 6);
      expect(TfLocaleFormat('ar-SA').firstWeekday, 7);
      expect(TfLocaleFormat('es').firstWeekday, 1);
      expect(TfLocaleFormat('es-MX').firstWeekday, 7);
    });
    test('weekdayOrder rotates from the first day', () {
      expect(TfLocaleFormat('es').weekdayOrder, [1, 2, 3, 4, 5, 6, 7]);
      expect(TfLocaleFormat('ar').weekdayOrder, [6, 7, 1, 2, 3, 4, 5]);
      expect(TfLocaleFormat('en').weekdayOrder.first, 7);
    });
  });

  group('dates', () {
    final d = LocalDate(2026, 11, 9); // a Monday
    test('numeric, medium and long per language', () {
      expect(TfLocaleFormat('en').formatDate(d, style: TfDateStyle.numeric),
          '09/11/2026');
      expect(TfLocaleFormat('zh').formatDate(d, style: TfDateStyle.numeric),
          '2026/11/09');
      expect(TfLocaleFormat('en').formatDate(d), '9 Nov 2026');
      expect(TfLocaleFormat('es').formatDate(d), '9 nov 2026');
      expect(TfLocaleFormat('zh').formatDate(d), '2026年11月9日');
      expect(TfLocaleFormat('ur').formatDate(d), '9 نومبر 2026');
      expect(TfLocaleFormat('en').formatDate(d, style: TfDateStyle.long),
          'Monday, 9 November 2026');
      expect(TfLocaleFormat('es').formatDate(d, style: TfDateStyle.long),
          'lunes, 9 de noviembre de 2026');
      expect(TfLocaleFormat('ar').formatDate(d, style: TfDateStyle.long),
          'الاثنين، 9 نوفمبر 2026');
    });
    test('native digits apply to dates', () {
      expect(TfLocaleFormat('ar', nativeDigits: true).formatDate(d),
          '٩ نوفمبر ٢٠٢٦');
    });
    test('every language has 12 months and 7 weekdays', () {
      for (final l in TfLang.values) {
        expect(monthNames[l], hasLength(12));
        expect(weekdayNames[l], hasLength(7));
        final short = shortMonthNames[l];
        if (short != null) expect(short, hasLength(12));
      }
    });
  });

  test('unknown locale falls back to English', () {
    expect(TfLocaleFormat('fr-FR').formatInt(1234), '1,234');
  });
}
