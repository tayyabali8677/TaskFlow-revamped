/// The categories in use, live (P7-T36).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../../../core/live/live_query.dart';
import '../../../di/category_providers.dart';

/// Every category some live task carries, with counts, A to Z.
final categoryUsageProvider =
    StreamProvider.autoDispose<List<CategoryUsage>>((ref) {
  final repo = ref.watch(categoryRepositoryProvider);
  return liveQuery(ref.watch(categoryChangesProvider), repo.usage);
});
