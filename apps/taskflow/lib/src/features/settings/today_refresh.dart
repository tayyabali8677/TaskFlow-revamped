/// Reloads every provider that caches rows, after something replaced the whole
/// database (a restore). Drift streams are also told by the restore itself;
/// this is the second line so nothing keeps a pre-restore value.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../today/today_providers.dart';

void invalidateDataDependentProviders(Ref ref) {
  ref.invalidate(openDueTasksProvider);
  ref.invalidate(completedTodayCountProvider);
  ref.invalidate(hasAnyTaskProvider);
  ref.invalidate(projectNameProvider);
  ref.invalidate(todayDataProvider);
}
