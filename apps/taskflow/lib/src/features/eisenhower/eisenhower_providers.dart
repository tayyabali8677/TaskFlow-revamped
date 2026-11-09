/// State behind the Eisenhower matrix (S-17): the quadrant rule (remembered
/// per device), the project filter (this visit only) and the open tasks.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/data_providers.dart' show preferenceStoreProvider;
import '../tasks/tasks_providers.dart';

const String eisenhowerImportantKey = 'eisenhower.important_at';
const String eisenhowerUrgentKey = 'eisenhower.urgent_days';

/// The rule, read from the device preferences; the standard rule while it
/// loads or when it cannot be read or holds something unusable.
class EisenhowerRuleNotifier extends AsyncNotifier<EisenhowerRule> {
  @override
  Future<EisenhowerRule> build() async {
    try {
      final prefs = await ref.watch(preferenceStoreProvider.future);
      final p = await prefs.get(eisenhowerImportantKey);
      final d = int.tryParse(await prefs.get(eisenhowerUrgentKey) ?? '');
      final priority = [
        for (final c in EisenhowerRule.thresholdChoices)
          if (c.dbValue == p) c,
      ];
      return EisenhowerRule(
        importantAtOrAbove: priority.isEmpty
            ? EisenhowerRule.standard.importantAtOrAbove
            : priority.first,
        urgentWithinDays: d != null && d >= 0 && d <= 60
            ? d
            : EisenhowerRule.standard.urgentWithinDays,
      );
    } on Object {
      return EisenhowerRule.standard;
    }
  }

  /// Stores [rule] and shows it. Throws when it cannot be stored, and then
  /// nothing changed.
  Future<void> set(EisenhowerRule rule) async {
    final prefs = await ref.read(preferenceStoreProvider.future);
    await prefs.set(eisenhowerImportantKey, rule.importantAtOrAbove.dbValue);
    await prefs.set(eisenhowerUrgentKey, '${rule.urgentWithinDays}');
    state = AsyncData(rule);
  }
}

final eisenhowerRuleProvider =
    AsyncNotifierProvider<EisenhowerRuleNotifier, EisenhowerRule>(
  EisenhowerRuleNotifier.new,
);

class EisenhowerProjectNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? projectId) => state = projectId;
}

/// The project the matrix is narrowed to, or null for all.
final eisenhowerProjectProvider =
    NotifierProvider<EisenhowerProjectNotifier, String?>(
  EisenhowerProjectNotifier.new,
);

/// Every open task (of the chosen project), live.
final eisenhowerTasksProvider =
    Provider.autoDispose<AsyncValue<List<TaskRow>>>((ref) {
  final project = ref.watch(eisenhowerProjectProvider);
  return ref.watch(
    smartViewTasksProvider(
      SmartView.all,
      filter: TaskFilter(projectId: project),
    ),
  );
});
