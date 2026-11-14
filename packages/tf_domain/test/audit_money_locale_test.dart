/// Final audit: locale formatting never changes a stored amount, and anything
/// a person copies back out of a formatted display either parses to the SAME
/// amount or is refused. It is never read as a different amount.
library;

import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  final rnd = Random(11);
  final amounts = <int>[
    0,
    1,
    5,
    99,
    100,
    101,
    999,
    1000,
    100000,
    123456,
    125050,
    99999999,
    1234567890,
    9007199254740991,
    for (var i = 0; i < 300; i++)
      rnd.nextInt(1 << 31) * (1 + rnd.nextInt(2000)),
  ];

  test('Arabic-Indic and Persian digit input parses to the same amount', () {
    for (final c in [Currency.pkr, Currency.usd, Currency.jpy, Currency.kwd]) {
      for (final m in amounts) {
        final money = Money(m.clamp(0, Money.maxMinorUnits), c);
        final latin = money.format(withSymbol: false, withGrouping: false);
        for (final base in [0x0660, 0x06F0]) {
          final native = String.fromCharCodes([
            for (final u in latin.codeUnits)
              u >= 0x30 && u <= 0x39 ? base + u - 0x30 : u,
          ]);
          expect(Money.tryParse(native, c), money, reason: '$native $c');
        }
        final fmt = TfLocaleFormat('ar', nativeDigits: true);
        final shown = fmt.formatFixed(money.minorUnits, c.decimals);
        expect(Money.tryParse(shown, c), money, reason: 'ar shown: $shown');
      }
    }
  });

  test('a formatted amount is never re-read as a different amount', () {
    for (final tag in ['en', 'es', 'zh', 'ar', 'ur']) {
      for (final native in [false, true]) {
        final fmt = TfLocaleFormat(tag, nativeDigits: native);
        for (final c in [
          Currency.pkr,
          Currency.usd,
          Currency.eur,
          Currency.jpy
        ]) {
          for (final m in amounts) {
            final minor = m.clamp(0, Money.maxMinorUnits);
            for (final signed in [minor, -minor]) {
              final money = Money(signed, c);
              final shown = fmt.formatMoney(money);
              final back = Money.tryParse(shown, c);
              expect(back == null || back == money, isTrue,
                  reason: '$tag native=$native "$shown" -> $back, not $money');
            }
          }
        }
      }
    }
  });

  test('formatting a value does not change it', () {
    const money = Money(125050, Currency.pkr);
    for (final tag in ['en', 'es', 'zh', 'ar', 'ur']) {
      TfLocaleFormat(tag, nativeDigits: true).formatMoney(money);
      expect(money.minorUnits, 125050);
    }
  });
}
