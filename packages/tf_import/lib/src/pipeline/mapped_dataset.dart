/// Runs every mapper over one dataset and merges their output into the single
/// ordered plan the runner applies.
library;

import '../legacy/v2/legacy_dataset.dart';
import '../mapping/finance/finance_mapper.dart';
import '../mapping/habits/habits_mapper.dart';
import '../mapping/mapping_core.dart';
import '../mapping/org_tasks/org_tasks_mapper.dart';

/// Knobs for the whole mapping pass. Defaults are the plan's (D8, D11).
final class ImportMappingOptions {
  const ImportMappingOptions({
    this.legacyZone = 'Asia/Karachi',
    this.finance = const FinanceMappingOptions(),
    this.habits = const HabitsMappingOptions(),
  });

  final String legacyZone;
  final FinanceMappingOptions finance;
  final HabitsMappingOptions habits;
}

/// The merged output of all mappers.
final class MappedDataset {
  MappedDataset({
    required this.dataset,
    required List<PlannedRow> rows,
    required List<MappingWarning> warnings,
    required Map<String, CollectionCounters> counters,
    required Map<String, int> extras,
    required this.finance,
    required this.habits,
  })  : rows = List.unmodifiable(rows),
        warnings = List.unmodifiable(warnings),
        counters = Map.unmodifiable(counters),
        extras = Map.unmodifiable(extras);

  final LegacyDataset dataset;

  /// Dependency order: organisation and tasks, habits, finance. Within the
  /// tasks table, the order the writer must be called (task numbers are
  /// allocated in call order).
  final List<PlannedRow> rows;
  final List<MappingWarning> warnings;
  final Map<String, CollectionCounters> counters;
  final Map<String, int> extras;

  /// Kept whole: the finance reconciliation needs its skipped-money list and
  /// account id map.
  final FinanceMappingResult finance;
  final HabitsMappingResult habits;
}

/// Maps all thirteen collections of [dataset]. Pure and deterministic; never
/// throws on record content.
MappedDataset mapDataset(
  LegacyDataset dataset, {
  ImportMappingOptions options = const ImportMappingOptions(),
}) {
  final org = mapOrganisationAndTasks(dataset, legacyZone: options.legacyZone);

  final ctx = MapperContext(legacyZone: options.legacyZone);
  final habits =
      mapHabitsDataset(dataset, context: ctx, options: options.habits);
  final finance =
      mapFinanceDataset(dataset, context: ctx, options: options.finance);

  final extras = <String, int>{...org.extras};
  for (final e in ctx.extras.entries) {
    extras[e.key] = (extras[e.key] ?? 0) + e.value;
  }

  return MappedDataset(
    dataset: dataset,
    rows: [...org.rows, ...habits.rows, ...finance.rows],
    warnings: [...org.warnings, ...ctx.warnings],
    counters: {...org.counters, ...ctx.counters},
    extras: extras,
    finance: finance,
    habits: habits,
  );
}
