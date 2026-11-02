/// End to end across phases, headless: a task (P1), a habit with a completion
/// (P4), a focus session (P3) and a mood log (P4) made on one install reach a
/// second install through the real sync engine over an in-memory mailbox, both
/// converge after further edits on both sides, and a backup taken before a
/// destructive change brings everything back on restore.
///
/// Real here, on purpose: two `TaskFlowDatabase`s (in-memory Drift), the real
/// repositories, `SyncService` with its `DriftReplicaStore`, the in-memory
/// mailbox hub of `tf_sync`, and the real `BackupService`. Nothing is mocked.
///
/// Plain `test()`, no `tester`: see `data_lifecycle_test.dart` for why.
///
/// Run: `cd apps/taskflow && flutter test test/e2e/cross_phase_sync_backup_test.dart`
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_sync/testing.dart' hide canonicalJson;

/// A [DeviceId] with a 16 hex character clock discriminator.
DeviceId _device(String disc) => DeviceId.parse(
      '00000000-0000-7000-${disc.substring(0, 4)}-${disc.substring(4)}',
    );

/// One install: its own database, repositories and sync service.
final class _Install {
  _Install._(this.disc, this.db, this.context, this.service)
      : tombstones = TombstoneService(db, context) {
    tasks = TaskRepository(db, context, tombstones);
    habits = HabitRepository(db, context, tombstones);
    moods = MoodRepository(db, context, tombstones);
    focus = FocusSessionRepository(db, context, tombstones);
    backup = BackupService(
      db,
      appVersion: 'e2e',
      now: () => DateTime.utc(2026, 11, 2, 12),
      syncContext: context,
    );
  }

  static Future<_Install> open(
    String disc,
    InMemoryMailboxHub hub,
    int Function() wall,
  ) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = TaskFlowDatabase(NativeDatabase.memory());
    final context = SyncContext(deviceId: _device(disc), wallClock: wall);
    final service = await SyncService.create(
      db: db,
      context: context,
      mailbox: hub.mailbox(disc),
      wallMs: wall,
      label: disc,
      platform: 'test',
    );
    return _Install._(disc, db, context, service);
  }

  final String disc;
  final TaskFlowDatabase db;
  final SyncContext context;
  final SyncService service;
  final TombstoneService tombstones;
  late final TaskRepository tasks;
  late final HabitRepository habits;
  late final MoodRepository moods;
  late final FocusSessionRepository focus;
  late final BackupService backup;

  /// Every row of every synced table, tombstones included, without the row
  /// envelope (which legitimately differs between installs).
  Future<List<String>> dump() async {
    final out = <String>[];
    for (final spec in syncEnabledTables) {
      final rows =
          await db.customSelect('SELECT * FROM ${spec.name} ORDER BY id').get();
      for (final r in rows) {
        final data = Map<String, Object?>.of(r.data)
          ..remove('updated_at')
          ..remove('last_device_id')
          ..remove('hlc');
        out.add('${spec.name} ${canonicalJson(data)}');
      }
    }
    return out;
  }
}

void main() {
  var wall = 1793610000000; // 2026-11-02T09:40Z
  late InMemoryMailboxHub hub;
  late _Install a;
  late _Install b;

  final day = LocalDate(2026, 11, 2);

  setUp(() async {
    wall = 1793610000000;
    hub = InMemoryMailboxHub(nowMs: () => wall);
    a = await _Install.open('a100000000000001', hub, () => wall);
    b = await _Install.open('b200000000000002', hub, () => wall);
  });

  tearDown(() async {
    await a.db.close();
    await b.db.close();
  });

  /// Both installs sync in turn, a few rounds, with time passing.
  Future<void> syncBoth() async {
    for (var round = 0; round < 4; round++) {
      wall += 30000;
      for (final i in [a, b]) {
        final r = await i.service.sync();
        expect(r.errors, isEmpty, reason: '${i.disc} round $round');
        expect(r.status, SyncStatus.ok);
      }
    }
  }

  Future<void> expectConverged() async {
    expect(await b.dump(), await a.dump());
    expect(await b.service.store.digest(), await a.service.store.digest());
    for (final i in [a, b]) {
      expect(await i.db.foreignKeyViolations(), isEmpty, reason: i.disc);
      expect(await i.service.store.readParked(), isEmpty, reason: i.disc);
    }
  }

  test(
      'task, habit completion, focus session and mood converge; a backup '
      'restores them after destructive edits', () async {
    // ── device A makes one of each ────────────────────────────────────────
    final task = await a.tasks.create(title: 'Write the audit', dueDate: day);
    final habit = await a.habits.create(name: 'Read', startDate: day);
    await a.habits.complete(habit.id, day);
    final started = DateTime(2026, 11, 2, 9).millisecondsSinceEpoch;
    final session = await a.focus.append(
      FocusRecord(
        id: FocusRecord.idFor(started, task.id, FocusPhase.work),
        kind: FocusPhase.work,
        taskId: task.id,
        taskTitle: task.title,
        startedAtMs: started,
        endedAtMs: started + 1500 * 1000,
        plannedSeconds: 1500,
        actualSeconds: 1500,
        completed: true,
        localDate: day,
      ),
    );
    await a.moods.log(day, 4, note: 'steady');

    await syncBoth();

    // ── device B sees all four ────────────────────────────────────────────
    expect((await b.tasks.find(task.id))!.title, 'Write the audit');
    expect((await b.habits.find(habit.id))!.name, 'Read');
    expect(
      (await b.habits.completionsBetween(habit.id, day, day)).single.date,
      day,
    );
    expect((await b.focus.find(session.id))!.actualSeconds, 1500);
    expect((await b.moods.onDate(day))!.level, 4);
    expect((await b.moods.onDate(day))!.note, 'steady');
    await expectConverged();

    // ── both sides edit while apart, then converge ────────────────────────
    await a.habits.complete(habit.id, day.addDays(-1)); // backfill on A
    await b.tasks.complete(task.id); // finish on B
    wall += 1000;
    await b.moods.log(day, 5, note: 'great'); // later edit on B wins
    await syncBoth();

    for (final i in [a, b]) {
      expect((await i.tasks.find(task.id))!.status, TaskStatus.completed,
          reason: i.disc);
      expect(
        (await i.habits.completionsBetween(habit.id, day.addDays(-1), day))
            .map((c) => c.date),
        [day.addDays(-1), day],
        reason: i.disc,
      );
      expect((await i.moods.onDate(day))!.level, 5, reason: i.disc);
    }
    await expectConverged();

    // ── back up A, mutate it, restore, and the data is intact ─────────────
    final before = await a.dump();
    final bytes = await a.backup.createBackup();

    await a.tasks.delete(task.id);
    await a.habits.uncomplete(habit.id, day);
    await a.moods.clear(day);
    await a.focus.delete(session.id);
    expect(await a.tasks.find(task.id), isNull);
    expect(await a.moods.onDate(day), isNull);

    await a.backup.restore(bytes);

    expect(await a.dump(), before);
    expect((await a.tasks.find(task.id))!.status, TaskStatus.completed);
    expect(
      (await a.habits.completionsBetween(habit.id, day.addDays(-1), day))
          .length,
      2,
    );
    expect((await a.moods.onDate(day))!.note, 'great');
    expect((await a.focus.find(session.id))!.actualSeconds, 1500);

    // The restored install still syncs: it neither loses nor duplicates, and
    // a write after the restore reaches the other side.
    wall += 60000;
    await a.moods.log(day, 3, note: 'after restore');
    await syncBoth();
    expect((await b.moods.onDate(day))!.note, 'after restore');
    expect((await b.tasks.find(task.id))!.status, TaskStatus.completed);
    await expectConverged();
  });
}
