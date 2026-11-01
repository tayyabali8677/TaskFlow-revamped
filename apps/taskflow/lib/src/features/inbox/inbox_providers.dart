/// Inbox providers: the list is `smartViewTasksProvider(SmartView.inbox)`; this
/// file adds the quiet badge count the shell and the view tabs read.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../tasks/tasks_providers.dart';

/// Number of Inbox tasks, or null while the counts have not arrived (show no
/// number rather than a false zero).
final inboxCountProvider = Provider<int?>(
  (ref) => ref.watch(
    smartViewCountsProvider.select((counts) => counts.value?[SmartView.inbox]),
  ),
);
