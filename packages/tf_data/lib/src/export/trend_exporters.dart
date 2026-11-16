/// The finance trends output (P16, S-69): every figure of the Trends screen
/// as one CSV, an exporter of the unified export framework.
///
/// It reads the ledger the same way the screen does (one `LedgerReadModel`
/// snapshot, then `FinanceAnalytics.trends` for the currency and period in
/// [ExportOptions.trendCurrency] and [ExportOptions.trendPeriod], and
/// `compareMonths` for [ExportOptions.trendCompareMonth]), so the file and the
/// charts show the same numbers. It never writes. Without a currency, or with
/// nothing recorded in it, the artifact is empty and no file is offered. The
/// cancellation flag is checked between steps, so a cancel writes nothing.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import '../repository/finance/ledger_read_model.dart';

/// Stable ids of the trends exporter.
abstract final class TrendExportIds {
  static const String csv = 'trends-csv';

  static const String group = 'trends';
}

final class TrendExporters {
  TrendExporters(this._db);

  final TaskFlowDatabase _db;

  /// The trends as CSV ([buildTrendsCsvRows]).
  Future<ExportArtifact> csv(ExportContext ctx) async {
    final currency = ctx.options.trendCurrency;
    final period = ctx.options.trendPeriod ?? FinanceTrendPeriod.months6;
    ExportArtifact empty() => ExportArtifact(
          fileName: exportFileName('trends', ExportFormat.csv, ctx.now),
          mimeType: ExportFormat.csv.mimeType,
          bytes: Uint8List(0),
          recordCount: 0,
        );
    if (currency == null) return empty();
    ctx.report(0, 3, 'read');
    final snapshot = await LedgerReadModel(_db).snapshot();
    ctx.cancellation.throwIfCancelled();
    final categories = await (_db.select(_db.financeCategories)
          ..where((c) => c.deletedAt.isNull()))
        .get();
    ctx.cancellation.throwIfCancelled();
    ctx.report(1, 3, 'build');
    final today = LocalDate(ctx.now.year, ctx.now.month, ctx.now.day);
    final trends = FinanceAnalytics.trends(
      snapshot.ledger,
      currency: currency,
      period: period,
      today: today,
    );
    if (!trends.hasRecords) return empty();
    final compare = ctx.options.trendCompareMonth;
    final rows = buildTrendsCsvRows(
      trends: trends,
      categoryNames: {for (final c in categories) c.id: c.name},
      comparison: compare == null
          ? null
          : FinanceAnalytics.compareMonths(
              snapshot.ledger.liveEntries,
              currency: currency,
              before: compare.plusMonths(-1),
              after: compare,
            ),
    );
    ctx.cancellation.throwIfCancelled();
    final bytes = encodeCsvBytes(
      rows,
      CsvOptions(utf8Bom: ctx.options.csvUtf8Bom),
    );
    ctx.report(3, 3);
    return ExportArtifact(
      fileName: exportFileName(
        'trends-${currency.code.toLowerCase()}-${period.name}',
        ExportFormat.csv,
        ctx.now,
      ),
      mimeType: ExportFormat.csv.mimeType,
      bytes: bytes,
      recordCount: rows.length - 1,
      counts: {'trends': rows.length - 1},
    );
  }
}
