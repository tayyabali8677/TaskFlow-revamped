import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

List<String> sortBy(String lang, List<String> xs, {bool numeric = false}) =>
    TextCollator.forLanguage(lang, numeric: numeric).sorted(xs, (s) => s);

void main() {
  group('foldText', () {
    test('Latin, Cyrillic and case', () {
      expect(foldText('Canción MAÑANA Ünï'), 'cancion manana uni');
      expect(foldText('ПРИВЕТ'), 'привет');
    });
    test('Arabic tashkeel, tatweel, alef, teh marbuta, yeh, kaf', () {
      expect(foldText('كِتَابٌ'), foldText('كتاب'));
      expect(foldText('كتــاب'), foldText('كتاب'));
      expect(foldText('أحمد'), foldText('احمد'));
      expect(foldText('مكتبة'), foldText('مكتبه'));
      expect(foldText('عربي'), foldText('عربی'));
      expect(foldText('ك'), foldText('ک'));
    });
    test('Urdu heh forms, zero-width joiner and digits', () {
      expect(foldText('ہم'), foldText('هم'));
      expect(foldText('کتاب‌یں'), foldText('کتابیں'));
      expect(foldText('٠١٢٣٤٥٦٧٨٩ ۰۱۲۳۴۵۶۷۸۹'), '0123456789 0123456789');
    });
    test('Chinese is unchanged', () {
      expect(foldText('购物清单'), '购物清单');
    });
    test('offsets map a folded match back to the original', () {
      final f = foldWithOffsets('El niño CANCIÓN');
      final i = f.text.indexOf('cancion');
      expect(f.sourceRange(i, i + 7), (8, 15));
      final a = foldWithOffsets('x كِتَابٌ');
      final (s, e) = a.sourceRange(2, 6); // the four letters
      expect(a.source.substring(s, e), 'كِتَاب');
    });
  });

  group('TextCollator', () {
    test('English: case and accents are not primary', () {
      expect(sortBy('en', ['banana', 'Apple', 'cherry', 'apple', 'Äpfel']),
          ['Äpfel', 'apple', 'Apple', 'banana', 'cherry']);
    });
    test('English: punctuation, then digits, then letters', () {
      expect(sortBy('en', ['b', '2', '(x)', 'a', '10']),
          ['(x)', '10', '2', 'a', 'b']);
    });
    test('numeric option reads runs of digits as numbers', () {
      expect(sortBy('en', ['task 10', 'task 2', 'task 1'], numeric: true),
          ['task 1', 'task 2', 'task 10']);
      expect(sortBy('en', ['task 10', 'task 2', 'task 1']),
          ['task 1', 'task 10', 'task 2']);
    });
    test('Spanish: ñ is a letter between n and o', () {
      expect(sortBy('es', ['oso', 'ñu', 'nube', 'nz', 'ñandú', 'zorro']),
          ['nube', 'nz', 'ñandú', 'ñu', 'oso', 'zorro']);
      // English folds it into n.
      expect(sortBy('en', ['oso', 'ñu', 'nz']), ['ñu', 'nz', 'oso']);
    });
    test('Spanish: an unaccented word comes before its accented twin', () {
      expect(sortBy('es', ['cancion', 'canción', 'cancha']),
          ['cancha', 'cancion', 'canción']);
    });
    test('Arabic: alphabet order, tashkeel ignored at the first level', () {
      expect(sortBy('ar', ['ياسر', 'بدر', 'أحمد', 'تامر', 'كِتاب', 'جميل']),
          ['أحمد', 'بدر', 'تامر', 'جميل', 'كِتاب', 'ياسر']);
      expect(sortBy('ar', ['كتابان', 'كِتَاب', 'كتاب']),
          ['كتاب', 'كِتَاب', 'كتابان']);
    });
    test('Urdu: the Urdu alphabet, not the code point order', () {
      // peh U+067E and tteh U+0679 sit after the Arabic block's other
      // letters by code point; here they follow beh and teh.
      expect(sortBy('ur', ['تار', 'پانی', 'بات', 'ٹوپی', 'ثمر', 'اب']),
          ['اب', 'بات', 'پانی', 'تار', 'ٹوپی', 'ثمر']);
      expect(sortBy('ur', ['گھر', 'کتاب', 'لڑکا', 'یار', 'ہاتھ', 'ن']),
          ['کتاب', 'گھر', 'لڑکا', 'ن', 'ہاتھ', 'یار']);
    });
    test('Chinese: code point order, after Latin', () {
      expect(sortBy('zh', ['购物', 'abc', '买菜', '1']), ['1', 'abc', '买菜', '购物']);
    });
    test('scripts are grouped: Latin, Arabic script, other', () {
      expect(
          sortBy('en', ['中文', 'ب', 'Привет', 'z']), ['z', 'ب', 'Привет', '中文']);
    });
    test('region and script suffixes are ignored', () {
      expect(TextCollator.forLanguage('es_MX').languageCode, 'es');
      expect(TextCollator.forLanguage('zh-Hans').languageCode, 'zh');
    });
    test('compare is total and antisymmetric', () {
      final c = TextCollator.forLanguage('es');
      const xs = ['a', 'A', 'á', 'ñ', 'n', 'N', '', ' ', '1', 'ب'];
      for (final a in xs) {
        for (final b in xs) {
          expect(c.compare(a, b).sign, -c.compare(b, a).sign, reason: '$a $b');
          if (a != b) expect(c.compare(a, b), isNot(0), reason: '$a $b');
        }
      }
    });
    test('sorted is stable for equal keys', () {
      final c = TextCollator.root;
      final out = c.sorted([(1, 'x'), (2, 'x'), (3, 'a')], (e) => e.$2);
      expect(out.map((e) => e.$1), [3, 1, 2]);
    });
  });
}
