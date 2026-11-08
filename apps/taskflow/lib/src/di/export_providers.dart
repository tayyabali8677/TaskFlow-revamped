/// Providers of the Export screen (P7-T38).
///
/// A place that may read the database provider: the screen and its controller
/// receive the exporter registry and the overview, never the database.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'providers.dart';

/// Every exporter over the working database. Override in tests with a registry
/// of fakes.
final exporterRegistryProvider = FutureProvider<ExporterRegistry>((ref) async {
  return buildExporterRegistry(await ref.watch(databaseProvider.future));
});

/// What there is to export. Counts of live rows; refreshed each time the
/// screen opens.
final exportOverviewProvider = FutureProvider.autoDispose<ExportOverview>((
  ref,
) async {
  final db = await ref.watch(databaseProvider.future);
  return DataExporter(db).overview();
});
