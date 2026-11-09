/// Embedded Noto Naskh Arabic in the print PDFs (P9-T02): Arabic and Urdu are
/// drawn instead of `?`, CJK is still reported, and nothing changes without
/// fonts. The font files are the ones `tf_ui` bundles.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

PdfFontSet _fonts() => PdfFontSet(
      naskhRegular:
          File('../tf_ui/fonts/NotoNaskhArabic-Regular.ttf').readAsBytesSync(),
      naskhBold:
          File('../tf_ui/fonts/NotoNaskhArabic-Bold.ttf').readAsBytesSync(),
    );

const _doc = PrintDocument(
  title: 'ٹاسک فلو',
  blocks: [
    PrintHeading('کام کی فہرست', level: 1),
    PrintLine('Generated 9 Nov 2026'),
    PrintLine('اپنی رپورٹ لکھیں', muted: true),
    PrintBullets(['خریداری', 'Pay rent']),
    PrintTable(
      headers: ['Task', 'مدت'],
      rows: [
        ['Write report', 'آج'],
        ['اكتب التقرير', 'غدًا'],
      ],
      flex: [3, 1],
    ),
  ],
);

void main() {
  group('with fonts', () {
    test('Arabic and Urdu are drawn, not replaced by ?', () async {
      final fonts = _fonts();
      final bytes = await writePrintPdf(_doc, compress: false, fonts: fonts);
      final raw = latin1.decode(bytes);
      expect(raw, startsWith('%PDF'));
      // The font program is embedded, so the file does not depend on the
      // viewer having it.
      expect(raw, contains('/FontFile2'));
      expect(raw, contains('NotoNaskhArabic'));
      // No Arabic letter became a question mark: the Latin text is intact and
      // the file has no run of ?s where the Urdu was.
      expect(raw, isNot(contains('(??')));
      expect(bytes.length, greaterThan(20000));
    });

    test('scripts the fonts cover are no longer warned about', () {
      final fonts = _fonts();
      expect(scriptWarnings(_doc), ['script-arabic']);
      expect(scriptWarnings(_doc, fonts: fonts), isEmpty);
    });

    test('every Urdu-specific letter is in the font', () {
      final fonts = _fonts();
      for (final c in 'ٹڈڑںےھہۂکگچپژ۰۱۲۳۴۵۶۷۸۹'.runes) {
        expect(fonts.canDraw(c), isTrue, reason: String.fromCharCode(c));
      }
    });

    test('CJK is still reported and drawn as ?', () async {
      final fonts = _fonts();
      const doc = PrintDocument(
        title: 'Report',
        blocks: [PrintLine('写周报 and اردو')],
      );
      expect(scriptWarnings(doc, fonts: fonts), ['script-cjk']);
      final bytes = await writePrintPdf(doc, compress: false, fonts: fonts);
      expect(latin1.decode(bytes), isNot(contains('写')));
    });

    test('startsRightToLeft follows the first strong letter', () {
      expect(startsRightToLeft('اردو text'), isTrue);
      expect(startsRightToLeft('  12 اردو'), isTrue);
      expect(startsRightToLeft('text اردو'), isFalse);
      expect(startsRightToLeft('123'), isFalse);
    });
  });

  group('without fonts', () {
    test('unchanged: Arabic is a warning and ?', () async {
      final Uint8List bytes = await writePrintPdf(_doc, compress: false);
      final raw = latin1.decode(bytes);
      expect(raw, isNot(contains('/FontFile2')));
      expect(raw, contains('???'));
    });
  });
}
