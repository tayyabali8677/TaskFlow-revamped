/// Categories (P7-T36): the repository over `tasks.category` and the stream
/// that says a task changed.
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. Like it, this is a place that may read the database provider.
library;

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import 'providers.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(
    ref.watch(databaseProvider).requireValue,
    ref.watch(taskRepositoryProvider),
  ),
);

/// Fires when any task is written: a category is text on a task.
final categoryChangesProvider = Provider<Stream<void>>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return db.tableUpdates(TableUpdateQuery.onAllTables([db.tasks])).map((_) {});
});
