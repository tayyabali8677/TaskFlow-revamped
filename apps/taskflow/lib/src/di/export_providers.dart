/// Providers of the Export screen (P7-T38).
///
/// A place that may read the database provider: the screen and its controller
/// receive the exporter registry and the overview, never the database.
library;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'providers.dart';

/// Every exporter over the working database. Override in tests with a registry
/// of fakes.
final exporterRegistryProvider = FutureProvider<ExporterRegistry>((ref) async {
  return buildExporterRegistry(
    await ref.watch(databaseProvider.future),
    pdfFonts: await loadPdfFonts(),
  );
});

/// The Noto Naskh Arabic files `tf_ui` bundles, for the print PDFs (P9-T02).
/// Null when they cannot be read: the PDFs then fall back to Latin-1 and the
/// Export screen names the scripts that could not be drawn.
Future<PdfFontSet?> loadPdfFonts() async {
  try {
    final regular = await rootBundle.load(
      'packages/tf_ui/fonts/NotoNaskhArabic-Regular.ttf',
    );
    final bold = await rootBundle.load(
      'packages/tf_ui/fonts/NotoNaskhArabic-Bold.ttf',
    );
    return PdfFontSet(
      naskhRegular: regular.buffer.asUint8List(
        regular.offsetInBytes,
        regular.lengthInBytes,
      ),
      naskhBold: bold.buffer.asUint8List(
        bold.offsetInBytes,
        bold.lengthInBytes,
      ),
    );
  } on Object {
    return null;
  }
}

/// What there is to export. Counts of live rows; refreshed each time the
/// screen opens.
final exportOverviewProvider = FutureProvider.autoDispose<ExportOverview>((
  ref,
) async {
  final db = await ref.watch(databaseProvider.future);
  return DataExporter(db).overview();
});
