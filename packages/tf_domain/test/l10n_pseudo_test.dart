import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  group('accented (en-XA)', () {
    test('accents, brackets and 40% growth', () {
      final p = pseudoLocalize('Quick add');
      expect(p, startsWith('['));
      expect(p, endsWith(']'));
      expect(RegExp('[A-Za-z]').hasMatch(p), isFalse, reason: p);
      // 8 letters of text plus the brackets: at least 40% longer.
      expect(p.length, greaterThanOrEqualTo(('Quick add'.length * 1.4).ceil()));
    });

    test('placeholders and plural syntax survive untouched', () {
      const m = '{count, plural, one{{count} task in Inbox} '
          'other{{count} tasks in Inbox}} for {name}';
      final p = pseudoLocalize(m);
      final a = parseIcu(m);
      final b = parseIcu(p);
      expect(icuArgNames(b), icuArgNames(a));
      expect(icuChoices(b).single.keys, ['one', 'other']);
      expect(p, contains('{name}'));
      expect(p, contains('{count}'));
      expect(p.contains('task'), isFalse);
    });

    test('quoted braces stay as written', () {
      expect(pseudoLocalize("Use '{' to open"), contains("'{'"));
    });

    test('digits and punctuation are not changed', () {
      expect(pseudoLocalize('3 of 10.'), contains('3'));
      expect(pseudoLocalize('3 of 10.'), contains('10'));
    });
  });

  group('rtl (ar-XB)', () {
    test('Arabic letters inside an RTL embedding and brackets', () {
      final p = pseudoLocalize('Settings', kind: PseudoKind.rtl);
      expect(p.startsWith('\u202B['), isTrue);
      expect(p.endsWith(']\u202C'), isTrue);
      expect(RegExp('[A-Za-z]').hasMatch(p), isFalse);
      expect(RegExp('[؀-ۿ]').hasMatch(p), isTrue);
    });

    test('keeps structure', () {
      const m = '{n, plural, one{{n} item} other{{n} items}}';
      final p = pseudoLocalize(m, kind: PseudoKind.rtl);
      expect(icuChoices(parseIcu(p)).single.keys, ['one', 'other']);
    });
  });

  test('pseudoArb: every key, parseable, same placeholders as English', () {
    final en = {
      '@@locale': 'en',
      'a': 'Hello {name}',
      '@a': {'description': 'x'},
      'b': '{c, plural, one{{c} file} other{{c} files}}',
      'who': '{g, select, f{She} other{They}}',
    };
    for (final kind in PseudoKind.values) {
      final arb = pseudoArb(en, kind: kind);
      expect(arb.keys, containsAll(['@@locale', 'a', 'b', 'who']));
      expect(arb.containsKey('@a'), isFalse);
      for (final key in ['a', 'b', 'who']) {
        expect(
          icuArgNames(parseIcu(arb[key] as String)),
          icuArgNames(parseIcu(en[key] as String)),
          reason: key,
        );
      }
    }
    expect(pseudoArb(en)['@@locale'], 'en_XA');
    expect(pseudoArb(en, kind: PseudoKind.rtl)['@@locale'], 'ar_XB');
  });
}
