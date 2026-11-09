/// P7 audit: typed numbers in a custom field. Urdu, Arabic and Persian digits
/// and the separators of other locales are what the owner types; a bare
/// `num.tryParse` rejects them, and accepts hexadecimal text.
library;

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

FieldParse number(String s) => parseFieldInput(CustomFieldKind.number, s);

void main() {
  group('number field input', () {
    test('Arabic-Indic and Persian digits are numbers', () {
      expect(number('١٢٣'), const FieldOk('123'));
      expect(number('۴۵۶'), const FieldOk('456'));
    });

    test('Arabic decimal and thousands separators are understood', () {
      expect(number('١٢٫٥'), const FieldOk('12.5'));
      expect(number('١٬٢٣٤'), const FieldOk('1234'));
      expect(number('١٬٢٣٤٫٥'), const FieldOk('1234.5'));
    });

    test('a decimal comma and grouped thousands are understood', () {
      expect(number('1,5'), const FieldOk('1.5'));
      expect(number('1,234'), const FieldOk('1234'));
      expect(number('1,234.5'), const FieldOk('1234.5'));
      expect(number('1.234,5'), const FieldOk('1234.5'));
      expect(number('1 234'), const FieldOk('1234'));
    });

    test('text that only looks like a number to Dart is refused', () {
      expect(number('0x1F'), const FieldInvalid(FieldProblem.notANumber));
      expect(number('Infinity'), const FieldInvalid(FieldProblem.notANumber));
      expect(number('NaN'), const FieldInvalid(FieldProblem.notANumber));
      expect(number('1_000'), const FieldInvalid(FieldProblem.notANumber));
    });

    test('ordinary input is unchanged', () {
      expect(number('12'), const FieldOk('12'));
      expect(number('-2.5'), const FieldOk('-2.5'));
      expect(number('.5'), const FieldOk('0.5'));
      expect(number('abc'), const FieldInvalid(FieldProblem.notANumber));
    });

    test('a coordinate is read the same way', () {
      expect(parseNumberInput('٣٣٫٦٩'), 33.69);
      expect(parseNumberInput('73,05'), 73.05);
      expect(parseNumberInput('x'), isNull);
    });
  });
}
