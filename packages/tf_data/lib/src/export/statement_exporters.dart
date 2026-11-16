/// The monthly statement outputs (P15-T06, S-68): a PDF and a CSV of one
/// account's month, as exporters of the unified export framework.
///
/// Both read the ledger the same way the Statements screen does (one
/// `LedgerReadModel` snapshot, then `StatementBuilder`), so the file and the
/// screen show the same opening balance, lines and closing balance. They never
/// write. The account and month come from [ExportOptions.statementAccountId]
/// and [ExportOptions.statementMonth]; without them, or for an account that no
/// longer exists, the artifact is empty and no file is offered.
///
/// The build happens in memory in steps; the cancellation flag is checked
/// between steps and inside the PDF writer, so a cancel writes nothing.
///
/// [ExportOptions.statementAsRecorded] builds both outputs as recorded at the
/// month end (the recorded instant of a row is its v7 id's time), and the PDF
/// prints that basis; the PDF also sets the month against the month before on
/// the same basis (P16).
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import '../repository/finance/ledger_read_model.dart';
import 'pdf_fonts.dart';
import 'pdf_writer.dart';
import 'print_exporters.dart' show scriptWarnings;

/// Stable ids of the statement exporters.
abstract final class StatementExportIds {
  static const String pdf = 'stmt-pdf';
  static const String csv = 'stmt-csv';

  static const String group = 'statement';
}

final class StatementExporters {
  StatementExporters(this._db, {this.compress = true, this.fonts});

  final TaskFlowDatabase _db;

  /// Off only in tests that read the text back out of the PDF.
  final bool compress;

  /// Embedded fonts for Arabic and Urdu; null keeps Latin-1 only.
  final PdfFontSet? fonts;

  ExportArtifact _empty(ExportFormat format, ExportContext ctx) =>
      ExportArtifact(
        fileName: exportFileName('statement', format, ctx.now),
        mimeType: format.mimeType,
        bytes: Uint8List(0),
        recordCount: 0,
      );

  Future<
      ({
        Statement statement,
        StatementComparison comparison,
        String account,
        Map<String, String> cats,
      })?> _read(ExportContext ctx, int steps) async {
    final accountId = ctx.options.statementAccountId;
    final month = ctx.options.statementMonth;
    if (accountId == null || month == null) return null;
    ctx.report(0, steps, 'read');
    final snapshot = await LedgerReadModel(_db).snapshot();
    ctx.cancellation.throwIfCancelled();
    if (snapshot.ledger.openingOf(accountId) == null) return null;
    final accounts = await (_db.select(_db.accounts)
          ..where((a) => a.id.equals(accountId) & a.deletedAt.isNull()))
        .get();
    if (accounts.isEmpty) return null;
    final categories = await (_db.select(_db.financeCategories)
          ..where((c) => c.deletedAt.isNull()))
        .get();
    ctx.cancellation.throwIfCancelled();
    ctx.report(1, steps, 'build');
    final asRecorded = ctx.options.statementAsRecorded;
    final recordedAt = !asRecorded
        ? const <String, int>{}
        : ctx.options.statementRecordedAt ??
            StatementBuilder.recordedAtFromIds(snapshot.ledger);
    final comparison = StatementBuilder.compareWithPrevious(
      snapshot.ledger,
      accountId: accountId,
      month: month,
      asOfRecorded: asRecorded
          ? ctx.options.statementMonthEnd ?? StatementBuilder.monthEndMillis
          : null,
      recordedAt: recordedAt,
    );
    return (
      statement: comparison.after,
      comparison: comparison,
      account: accounts.single.name,
      cats: {for (final c in categories) c.id: c.name},
    );
  }

  String _kind(ExportContext ctx) => ctx.options.statementAsRecorded
      ? 'statement-${ctx.options.statementMonth}-as-recorded'
      : 'statement-${ctx.options.statementMonth}';

  /// The statement as a PDF, in the language and number format the options
  /// carry. Arabic and Urdu text is drawn with the embedded Naskh when
  /// [fonts] is set.
  Future<ExportArtifact> pdf(ExportContext ctx) async {
    final read = await _read(ctx, 4);
    if (read == null) return _empty(ExportFormat.pdf, ctx);
    final labels = ctx.options.statementLabels ?? StatementLabels.english;
    final doc = buildStatementDocument(
      statement: read.statement,
      accountName: read.account,
      categoryNames: read.cats,
      labels: labels,
      generatedOn: LocalDate(ctx.now.year, ctx.now.month, ctx.now.day),
      canDraw: fonts?.canDraw,
      comparison: read.comparison,
    );
    ctx.cancellation.throwIfCancelled();
    ctx.report(2, 4, 'write');
    final bytes = await writePrintPdf(
      doc,
      compress: compress,
      fonts: fonts,
      cancellation: ctx.cancellation,
    );
    ctx.report(4, 4);
    return ExportArtifact(
      fileName: exportFileName(_kind(ctx), ExportFormat.pdf, ctx.now),
      mimeType: ExportFormat.pdf.mimeType,
      bytes: bytes,
      recordCount: read.statement.lines.length,
      counts: {'statement': read.statement.lines.length},
      warnings: scriptWarnings(doc, fonts: fonts),
    );
  }

  /// The statement as CSV: an opening row, every line, a closing row, money
  /// in integer minor units with the ISO currency code.
  Future<ExportArtifact> csv(ExportContext ctx) async {
    final read = await _read(ctx, 3);
    if (read == null) return _empty(ExportFormat.csv, ctx);
    final rows = buildStatementCsvRows(
      statement: read.statement,
      categoryNames: read.cats,
    );
    ctx.cancellation.throwIfCancelled();
    final bytes = encodeCsvBytes(
      rows,
      CsvOptions(utf8Bom: ctx.options.csvUtf8Bom),
    );
    ctx.report(3, 3);
    return ExportArtifact(
      fileName: exportFileName(_kind(ctx), ExportFormat.csv, ctx.now),
      mimeType: ExportFormat.csv.mimeType,
      bytes: bytes,
      recordCount: read.statement.lines.length,
      counts: {'statement': read.statement.lines.length},
    );
  }
}
