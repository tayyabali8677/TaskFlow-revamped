/// Final audit: the fold must never lose a note's own text or point a
/// highlight at the wrong characters, for Arabic, Urdu, Chinese and Spanish.
library;

import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  test('decomposed accents (macOS, iOS paste) fold like precomposed ones', () {
    expect(foldText('Canción'), 'cancion');
    expect(foldText('Canción'), foldText('Canción'));
    expect(foldText('ñ'), 'n');
  });

  test('full-width Latin and digits from a Chinese IME fold to ASCII', () {
    expect(foldText('ＡＢＣ１２３'), 'abc123');
    expect(foldText('　'), ' ');
  });

  test('foldWithOffsets agrees with foldText', () {
    const samples = [
      'Canción',
      'كِتَابٌ مَرْحَباً',
      'ہماری کتاب',
      '购物清单 \u{20BB7}野家',
      'ＡＢＣ',
      'canción',
      'a‍b',
    ];
    for (final s in samples) {
      expect(foldWithOffsets(s).text, foldText(s), reason: s);
    }
  });

  test('a highlight range always covers text that folds to the query', () {
    const alphabet = [
      'a', 'B', 'é', 'é', 'ñ', 'ك', 'ک', 'ي', 'ی', 'ە', 'ۃ', 'ة', 'ـ',
      'َ', '‌', '٣', '۴', '清', '单', '\u{20BB7}', ' ', 'Ａ', '１',
      'ß',
      'İ', // lower-cases to two code units
    ];
    final rnd = Random(7);
    for (var i = 0; i < 4000; i++) {
      final s = [
        for (var k = 0; k < 1 + rnd.nextInt(12); k++)
          alphabet[rnd.nextInt(alphabet.length)]
      ].join();
      final f = foldWithOffsets(s);
      if (f.text.isEmpty) continue;
      final a = rnd.nextInt(f.text.length);
      final b = a + 1 + rnd.nextInt(f.text.length - a);
      final q = f.text.substring(a, b);
      final (from, to) = f.sourceRange(a, b);
      expect(from >= 0 && to <= s.length && from < to, isTrue, reason: s);
      if (from > 0) {
        expect(s.codeUnitAt(from - 1) & 0xFC00, isNot(0xD800), reason: s);
      }
      expect(foldText(s.substring(from, to)).contains(q), isTrue,
          reason: 'source "$s" query "$q" range $from-$to');
    }
  });
}
