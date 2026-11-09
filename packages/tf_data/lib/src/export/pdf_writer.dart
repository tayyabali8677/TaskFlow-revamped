/// Turns a [PrintDocument] into PDF bytes with the pure Dart `pdf` package
/// (P7-T39). No native code, so it is the same on Windows and Android.
///
/// **Fonts.** The standard Helvetica of the PDF format, which needs no file
/// and covers Latin-1, plus, when the caller passes a [PdfFontSet] (P9-T02),
/// an embedded Noto Naskh Arabic as the per-character fallback for Arabic and
/// Urdu. Anything neither font covers (CJK, Devanagari, emoji) cannot be
/// drawn: [pdfSafeText] replaces it with `?`, and the exporter reports which
/// scripts were affected so the screen can say so.
///
/// **Arabic and Urdu limits.** The `pdf` package does the joining and the
/// right-to-left ordering itself, by substituting Unicode presentation forms
/// and reversing words, not by running the font's OpenType shaping (GSUB/GPOS).
/// So letters join and lines run right to left, but mark positioning
/// (tashkeel), optional ligatures and contextual Urdu forms the presentation
/// forms lack are not applied, and a line that mixes Arabic with Latin or
/// digits is ordered by that simple rule rather than the full bidi algorithm.
/// Table columns are not mirrored. See DECISIONS.md P9-T02.
///
/// **Memory.** Pages are laid out by `MultiPage`, which splits a long table
/// across pages row by row; the document is built block by block and the
/// cancellation flag is checked between blocks.
library;

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:tf_domain/tf_domain.dart';

import 'pdf_fonts.dart';

/// The bytes of [doc]. [compress] is off in tests that read the text back
/// out of the file. Throws [ExportCancelled] when [cancellation] is set.
Future<Uint8List> writePrintPdf(
  PrintDocument doc, {
  bool compress = true,
  PdfFontSet? fonts,
  ExportCancellation? cancellation,
  void Function(int done, int total)? onBlock,
}) async {
  final base = pw.Font.helvetica();
  final bold = pw.Font.helveticaBold();
  final regularFallback = fonts == null
      ? const <pw.Font>[]
      : [pw.Font.ttf(ByteData.sublistView(fonts.naskhRegular))];
  final boldFallback = fonts == null
      ? const <pw.Font>[]
      : [pw.Font.ttf(ByteData.sublistView(fonts.naskhBold))];
  final theme = pw.ThemeData.withFont(
    base: base,
    bold: bold,
    fontFallback: regularFallback,
  );
  final canDraw = fonts?.canDraw;
  String safe(String t) => pdfSafeText(t, canDraw: canDraw);
  final document = pw.Document(
    compress: compress,
    title: safe(doc.title),
    creator: 'TaskFlow',
    theme: theme,
  );

  const body = pw.TextStyle(fontSize: 10);
  const muted = pw.TextStyle(fontSize: 9, color: PdfColors.grey700);
  final head = pw.TextStyle(
    font: bold,
    fontSize: 10,
    fontFallback: boldFallback,
  );

  // A string that starts with an Arabic-script letter runs right to left and
  // is right-aligned; everything else is left to right as before.
  pw.Widget textWidget(String t, pw.TextStyle style) {
    final safeText = safe(t);
    final rtl = fonts != null && startsRightToLeft(safeText);
    final widget = pw.Text(
      safeText,
      style: style,
      textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      textAlign: rtl ? pw.TextAlign.right : pw.TextAlign.left,
    );
    // A right-to-left paragraph sits against the right edge of its box.
    return rtl
        ? pw.Align(alignment: pw.Alignment.centerRight, child: widget)
        : widget;
  }

  final widgets = <pw.Widget>[];
  for (var i = 0; i < doc.blocks.length; i++) {
    cancellation?.throwIfCancelled();
    onBlock?.call(i, doc.blocks.length);
    switch (doc.blocks[i]) {
      case PrintHeading(:final text, :final level):
        widgets.add(pw.Padding(
          padding: pw.EdgeInsets.only(top: level == 1 ? 0 : 14, bottom: 6),
          child: textWidget(
            text,
            pw.TextStyle(
              font: bold,
              fontSize: level == 1 ? 20 : 13,
              fontFallback: boldFallback,
            ),
          ),
        ));
      case PrintLine(:final text, muted: final quiet):
        widgets.add(pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: textWidget(text, quiet ? muted : body),
        ));
      case PrintBullets(:final items):
        for (final item in items) {
          widgets.add(pw.Padding(
            padding: const pw.EdgeInsets.only(left: 8, bottom: 2),
            child: textWidget('- $item', body),
          ));
        }
      case PrintTable(:final headers, :final rows, :final flex):
        final columns = headers.isNotEmpty
            ? headers.length
            : (rows.isEmpty ? 1 : rows.first.length);
        widgets.add(pw.Table(
          border: const pw.TableBorder(
            horizontalInside: pw.BorderSide(
              color: PdfColors.grey400,
              width: 0.5,
            ),
            bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.5),
            top: pw.BorderSide(color: PdfColors.grey400, width: 0.5),
          ),
          columnWidths: {
            for (var c = 0; c < columns; c++)
              c: pw.FlexColumnWidth(
                c < flex.length ? flex[c].toDouble() : 1,
              ),
          },
          children: [
            if (headers.isNotEmpty)
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  for (final h in headers)
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: textWidget(h, head),
                    ),
                ],
              ),
            for (final row in rows)
              pw.TableRow(
                children: [
                  for (var c = 0; c < columns; c++)
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: textWidget(c < row.length ? row[c] : '', body),
                    ),
                ],
              ),
          ],
        ));
    }
  }
  cancellation?.throwIfCancelled();

  document.addPage(
    pw.MultiPage(
      pageFormat: doc.landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          '${context.pageNumber} / ${context.pagesCount}',
          style: muted,
        ),
      ),
      build: (context) => widgets,
    ),
  );
  final bytes = await document.save();
  cancellation?.throwIfCancelled();
  return Uint8List.fromList(bytes);
}
