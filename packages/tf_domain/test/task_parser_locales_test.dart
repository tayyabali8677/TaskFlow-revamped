/// P9-T05 / D-15: capture parsing stays English-first. In every other locale
/// the structured tokens (`#category`, `@tag`, `!priority`, `p1`, ISO dates,
/// `30m`) work around the person's own words, and localized relative words
/// ("mañana", "明天") are NOT guessed: they stay in the title.
library;

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

final DateTime _now = DateTime(2026, 11, 4, 9, 30); // a Wednesday

ParseResult parse(String s) => TaskParser(clock: () => _now).parse(s);

String d(ParsedToken t) => '${t.type.name}=${switch (t.value) {
      final LocalDate v => v.toString(),
      final Priority p => p.dbValue,
      final Object? o => '$o',
    }}';

void main() {
  group('structured tokens next to non-English text', () {
    const cases = <String, (String, List<String>)>{
      // Chinese (no spaces inside a phrase, spaces before the tokens)
      '买牛奶 #家 @购物 !high 2026-12-01': (
        '买牛奶',
        ['category=家', 'tag=购物', 'priority=high', 'date=2026-12-01'],
      ),
      '写周报 p1': ('写周报', ['priority=very_high']),
      '开会 @工作 30m': ('开会', ['tag=工作', 'estimate=30']),
      // Urdu
      'دودھ خریدیں #گھر @خریداری !high 2026-12-01': (
        'دودھ خریدیں',
        ['category=گھر', 'tag=خریداری', 'priority=high', 'date=2026-12-01'],
      ),
      // Arabic, with Arabic-Indic digits in the ISO date
      'شراء الحليب !urgent ٢٠٢٦-١٢-٠١': (
        'شراء الحليب',
        ['priority=very_high', 'date=2026-12-01'],
      ),
      // Spanish with accents
      'Comprar leche #casa @compras !low 2026-12-01': (
        'Comprar leche',
        ['category=casa', 'tag=compras', 'priority=low', 'date=2026-12-01'],
      ),
      'Llamar a María p2': ('Llamar a María', ['priority=high']),
    };
    cases.forEach((input, want) {
      test(input, () {
        final r = parse(input);
        expect(r.title, want.$1);
        expect([for (final t in r.tokens) d(t)], want.$2);
      });
    });
  });

  group('localized relative words are not guessed (D-15)', () {
    const untouched = <String>[
      'Comprar leche mañana',
      'Reunión el lunes',
      'Pagar el alquiler hoy',
      '明天开会',
      '下周一 交报告',
      'کل میٹنگ ہے',
      'اجتماع غدا',
      // Spanish words that equal English month or weekday abbreviations.
      'Ir al mar',
      'Un vaso de agua en mar',
      'Dom Pérez',
    ];
    for (final input in untouched) {
      test(input, () {
        final r = parse(input);
        expect(r.tokens, isEmpty, reason: '$input -> ${r.tokens}');
        expect(r.title, input);
      });
    }
  });

  test('English words still parse inside a mixed-language line', () {
    final r = parse('开会 tomorrow at 3pm');
    expect(r.title, '开会');
    expect(r.firstOf(TokenType.date)?.value, LocalDate(2026, 11, 5));
    expect(r.firstOf(TokenType.time), isNotNull);
  });
}
