/// A tiny real-database world for the recurrence tests: repositories over an
/// in-memory database, no widgets.
library;

import 'package:drift/native.dart';
import 'package:taskflow/src/features/recurrence/occurrence_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

final class SeriesWorld {
  SeriesWorld._(this.db, this.sync) {
    tombstones = TombstoneService(db, sync);
    rules = RecurrenceRuleRepository(db, sync, tombstones);
    overrides = RecurrenceOverrideRepository(db, sync, tombstones);
    tasks = TaskRepository(db, sync, tombstones);
  }

  static Future<SeriesWorld> open() async {
    final db = TaskFlowDatabase(NativeDatabase.memory());
    final id = await DeviceProvisioning(db)
        .ensureDevice(platform: 'windows', label: 'test');
    return SeriesWorld._(db, SyncContext(deviceId: id));
  }

  final TaskFlowDatabase db;
  final SyncContext sync;
  late final TombstoneService tombstones;
  late final RecurrenceRuleRepository rules;
  late final RecurrenceOverrideRepository overrides;
  late final TaskRepository tasks;

  Future<void> close() => db.close();

  /// A series over a new template.
  Future<RecurrenceRuleEntry> add(
    String title,
    RecurrenceRule rule, {
    Priority priority = Priority.medium,
  }) =>
      rules.createWithTemplate(title: title, rule: rule, priority: priority);

  Future<List<RecurrenceSeries>> series() => rules.listSeries();

  Future<OccurrenceList> list(
    SmartView view,
    LocalDate today, {
    OccurrenceFilter filter = const OccurrenceFilter(),
  }) async =>
      occurrencesFor(
        series: await series(),
        view: view,
        today: today,
        filter: filter,
      );
}
