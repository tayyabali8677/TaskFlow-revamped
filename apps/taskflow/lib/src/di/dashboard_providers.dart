/// The Today dashboard's widget layout (P7-T29): the repository and the stream
/// that says it changed.
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. Like it, this is a place that may read the database provider; widgets
/// receive the repository and a plain `Stream<void>`.
library;

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import 'providers.dart';

TaskFlowDatabase _db(Ref ref) => ref.watch(databaseProvider).requireValue;
SyncContext _sync(Ref ref) => ref.watch(syncContextProvider).requireValue;

/// The widgets of the Today dashboard, their order, size and settings.
final dashboardWidgetRepositoryProvider = Provider<DashboardWidgetRepository>(
  (ref) => DashboardWidgetRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Fires when a dashboard widget row is written (by this device, an import or
/// sync).
final dashboardChangesProvider = Provider<Stream<void>>((ref) {
  final db = _db(ref);
  return db
      .tableUpdates(TableUpdateQuery.onAllTables([db.dashboardWidgets]))
      .map((_) {});
});
