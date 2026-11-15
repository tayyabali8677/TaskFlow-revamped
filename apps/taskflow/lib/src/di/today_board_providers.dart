/// The Today dashboard's read-only queries (P12-T02).
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. Like it, this is a place that may read the database provider:
/// widgets receive the reader, never the database.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import 'providers.dart';
import 'time_providers.dart';

/// The day's schedule, the month's markers and project progress.
final todayBoardReaderProvider = Provider<TodayBoardReader>(
  (ref) => TodayBoardReader(
    ref.watch(databaseProvider).requireValue,
    ref.watch(schedulingRepositoryProvider),
  ),
);
