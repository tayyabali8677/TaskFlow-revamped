/// Turns a [PrintDocument] into PDF bytes with the pure Dart `pdf` package
/// (P7-T39). No native code, so it is the same on Windows and Android.
///
/// **Fonts.** The standard Helvetica of the PDF format, which needs no file
/// and covers Latin-1. The app ships no font files, so Arabic, Urdu, CJK and
/// other scripts cannot be embedded: [pdfSafeText] replaces them with `?`, and
/// the exporter reports which scripts were affected so the screen can say so.
/// Embedding Noto fonts is P9-T02.
///
/// **Memory.** Pages are laid out by `MultiPage`, which splits a long table
/// across pages row by row; the document is built block by block and the
/// cancellation flag is checked between blocks.
library;

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:tf_domain/tf_domain.dart';

/// The bytes of [doc]. [compress] is off in tests that read the text back
/// out of the file. Throws [ExportCancelled] when [cancellation] is set.
Future<Uint8List> writePrintPdf(
  PrintDocument doc, {
  bool compress = true,
  ExportCancellation? cancellation,
  void Function(int done, int total)? onBlock,
}) async {
  final base = pw.Font.helvetica();
  final bold = pw.Font.helveticaBold();
  final theme = pw.ThemeData.withFont(base: base, bold: bold);
  final document = pw.Document(
    compress: compress,
    title: pdfSafeText(doc.title),
    creator: 'TaskFlow',
    theme: theme,
  );

  const body = pw.TextStyle(fontSize: 10);
  const muted = pw.TextStyle(fontSize: 9, color: PdfColors.grey700);
  final head = pw.TextStyle(font: bold, fontSize: 10);

  pw.Widget text(String t, pw.TextStyle style) =>
      pw.Text(pdfSafeText(t), style: style);

  final widgets = <pw.Widget>[];
  for (var i = 0; i < doc.blocks.length; i++) {
    cancellation?.throwIfCancelled();
    onBlock?.call(i, doc.blocks.length);
    switch (doc.blocks[i]) {
      case PrintHeading(:final text, :final level):
        widgets.add(pw.Padding(
          padding: pw.EdgeInsets.only(top: level == 1 ? 0 : 14, bottom: 6),
          child: pw.Text(
            pdfSafeText(text),
            style: pw.TextStyle(font: bold, fontSize: level == 1 ? 20 : 13),
          ),
        ));
      case PrintLine(:final text, muted: final quiet):
        widgets.add(pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Text(pdfSafeText(text), style: quiet ? muted : body),
        ));
      case PrintBullets(:final items):
        for (final item in items) {
          widgets.add(pw.Padding(
            padding: const pw.EdgeInsets.only(left: 8, bottom: 2),
            child: pw.Text('- ${pdfSafeText(item)}', style: body),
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
                      child: text(h, head),
                    ),
                ],
              ),
            for (final row in rows)
              pw.TableRow(
                children: [
                  for (var c = 0; c < columns; c++)
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: text(c < row.length ? row[c] : '', body),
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
