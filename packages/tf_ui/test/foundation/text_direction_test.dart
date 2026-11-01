import 'package:flutter/painting.dart' show TextDirection;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  group('tfContentDirection', () {
    test('Urdu, Arabic and Hebrew read right to left', () {
      expect(tfContentDirection('دودھ خریدیں'), TextDirection.rtl);
      expect(tfContentDirection('اشتري الحليب'), TextDirection.rtl);
      expect(tfContentDirection('קנה חלב'), TextDirection.rtl);
    });

    test('Latin and other left-to-right scripts read left to right', () {
      expect(tfContentDirection('Buy milk'), TextDirection.ltr);
      expect(tfContentDirection('Ärger'), TextDirection.ltr);
    });

    test('the first strong character wins, not the majority', () {
      expect(tfContentDirection('Call دودھ'), TextDirection.ltr);
      expect(tfContentDirection('دودھ call mum now'), TextDirection.rtl);
    });

    test('digits, spaces and punctuation are neutral', () {
      expect(tfContentDirection(''), isNull);
      expect(tfContentDirection('  12 - 3 '), isNull);
      expect(tfContentDirection('١٢٣'), isNull);
      expect(tfContentDirection('123 دودھ'), TextDirection.rtl);
    });
  });
}
