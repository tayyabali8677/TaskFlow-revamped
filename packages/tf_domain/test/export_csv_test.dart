import 'dart:convert';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  group('quoting', () {
    test('plain cells are written as they are', () {
      expect(csvCell('hello'), 'hello');
      expect(csvCell(42), '42');
      expect(csvCell(-5), '-5');
      expect(csvCell(1.5), '1.5');
      expect(csvCell(true), 'true');
      expect(csvCell(null), '');
    });

    test('a cell with the delimiter, a quote or a line break is quoted', () {
      expect(csvCell('a,b'), '"a,b"');
      expect(csvCell('say "hi"'), '"say ""hi"""');
      expect(csvCell('two\nlines'), '"two\nlines"');
      expect(csvCell('cr\rhere'), '"cr\rhere"');
      expect(csvCell(' padded '), '" padded "');
    });

    test('empty string is quoted, null is not', () {
      expect(csvCell(''), '""');
      expect(csvCell(null), '');
    });

    test('a non-finite double is an empty field', () {
      expect(csvCell(double.nan), '');
      expect(csvCell(double.infinity), '');
    });

    test('an instant is UTC ISO 8601', () {
      expect(
        csvCell(DateTime.utc(2026, 11, 8, 9, 30)),
        '2026-11-08T09:30:00.000Z',
      );
    });

    test('another delimiter quotes on that delimiter only', () {
      const o = CsvOptions(delimiter: ';');
      expect(csvCell('a,b', o), 'a,b');
      expect(csvCell('a;b', o), '"a;b"');
    });
  });

  group('formula injection guard', () {
    test('text that starts with = + - @ tab or CR is neutralised', () {
      expect(csvCell('=1+1'), "'=1+1");
      expect(csvCell('+44 20'), "'+44 20");
      expect(csvCell('-2+3'), "'-2+3");
      expect(csvCell('@SUM(A1)'), "'@SUM(A1)");
      expect(csvCell('\t=cmd'), "'\t=cmd");
      expect(csvCell('\r=cmd'), '"\'\r=cmd"');
    });

    test('the classic payloads are all disarmed', () {
      const payloads = [
        '=HYPERLINK("http://evil","click")',
        "=cmd|' /C calc'!A0",
        '@SUM(1+1)*cmd|\' /C calc\'!A0',
        '+1+1',
        '-1+1',
        '=1+1,=2+2',
      ];
      for (final p in payloads) {
        final out = decodeCsv(encodeCsv([
          [p],
        ])).single.single;
        expect(out.startsWith("'"), isTrue, reason: p);
        expect(out.substring(1), p);
      }
    });

    test('numbers are never guarded, so -5 stays a number', () {
      expect(csvCell(-5), '-5');
      expect(csvCell(-0.25), '-0.25');
    });

    test('text that only contains a formula character is left alone', () {
      expect(csvCell('a=b'), 'a=b');
      expect(csvCell('well-known'), 'well-known');
      expect(csvCell('me@example.com'), 'me@example.com');
    });

    test('the guard can be turned off', () {
      expect(csvCell('=1', const CsvOptions(guardFormulas: false)), '=1');
    });

    test('the guard applies to headers too', () {
      expect(
          encodeCsv([
            ['=bad', 'ok'],
          ]),
          "'=bad,ok\r\n");
    });
  });

  group('rows and bytes', () {
    test('rows end in CRLF, including the last', () {
      expect(
          encodeCsv([
            ['a', 'b'],
            ['1', '2'],
          ]),
          'a,b\r\n1,2\r\n');
    });

    test('no rows is an empty file', () {
      expect(encodeCsv(const []), '');
    });

    test('a row of one empty field survives as a row', () {
      final rows = decodeCsv(encodeCsv([
        [null],
        ['x'],
      ]));
      expect(rows, [
        [''],
        ['x'],
      ]);
    });

    test('the BOM is three bytes in front when asked for', () {
      final plain = encodeCsvBytes([
        ['é'],
      ]);
      final bom = encodeCsvBytes(
        [
          ['é'],
        ],
        const CsvOptions(utf8Bom: true),
      );
      expect(plain.take(3), isNot([0xEF, 0xBB, 0xBF]));
      expect(bom.take(3), [0xEF, 0xBB, 0xBF]);
      expect(bom.skip(3), plain);
      expect(utf8.decode(plain), 'é\r\n');
    });
  });

  group('round trip', () {
    test('awkward text survives write then read', () {
      final rows = <List<String>>[
        ['title', 'notes'],
        ['plain', 'simple'],
        ['has, comma', 'has "quotes"'],
        ['two\nlines', 'crlf\r\nline'],
        ['  spaces  ', ''],
        ['emoji \u{1F600}', 'Urdu اردو'],
        ['中文，逗号', 'semi;colon'],
      ];
      final back = decodeCsv(encodeCsv(rows));
      expect(back, rows);
    });

    test('a BOM is skipped on read', () {
      final text = utf8.decode(
        encodeCsvBytes(
          [
            ['a'],
          ],
          const CsvOptions(utf8Bom: true),
        ),
        allowMalformed: true,
      );
      expect(decodeCsv(text), [
        ['a'],
      ]);
    });

    test('guarded cells read back with their apostrophe', () {
      expect(
          decodeCsv(encodeCsv([
            ['=x', 'y'],
          ])),
          [
            ["'=x", 'y'],
          ]);
    });

    test('a file with no final line break still reads', () {
      expect(decodeCsv('a,b\r\n1,2'), [
        ['a', 'b'],
        ['1', '2'],
      ]);
      expect(decodeCsv('a,b\n1,2\n'), [
        ['a', 'b'],
        ['1', '2'],
      ]);
    });

    test('a thousand generated rows round trip exactly', () {
      const alphabet = ['a', ' ', ',', '"', '\n', '=', '-', 'é', '中', "'"];
      final rows = <List<String>>[];
      for (var i = 0; i < 1000; i++) {
        rows.add([
          for (var c = 0; c < 3; c++)
            List.generate(
              1 + (i * 7 + c) % 6,
              (k) => alphabet[(i * 31 + c * 17 + k * 13) % alphabet.length],
            ).join(),
        ]);
      }
      // Compare after the guard: a leading formula character gains one
      // apostrophe, nothing else changes.
      final back = decodeCsv(encodeCsv(rows));
      expect(back, hasLength(rows.length));
      for (var i = 0; i < rows.length; i++) {
        for (var c = 0; c < 3; c++) {
          final original = rows[i][c];
          final expected =
              original.isNotEmpty && '=+-@\t\r'.contains(original[0])
                  ? "'$original"
                  : original;
          expect(back[i][c], expected, reason: 'row $i cell $c');
        }
      }
    });
  });
}
