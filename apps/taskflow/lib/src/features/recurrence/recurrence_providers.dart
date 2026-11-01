/// Recurrence streams: rules and the overrides of one rule.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/providers.dart';

part 'recurrence_providers.g.dart';

/// Every live recurrence rule (the S-18 list).
@riverpod
Stream<List<RecurrenceRuleEntry>> recurrenceRules(Ref ref) =>
    ref.watch(recurrenceRuleRepositoryProvider).watchAll();

/// The rule bound to one task, or null.
@riverpod
Stream<RecurrenceRuleEntry?> recurrenceRuleForTask(Ref ref, String taskId) =>
    ref.watch(recurrenceRuleRepositoryProvider).watchForTask(taskId);

/// Overrides (skip, reschedule, note) of one rule.
@riverpod
Stream<List<OccurrenceOverride>> overridesForRule(Ref ref, String ruleId) =>
    ref.watch(recurrenceOverrideRepositoryProvider).watchForRule(ruleId);
