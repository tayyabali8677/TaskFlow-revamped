/// The facts behind records and the wrapped, read from the stored rows.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  test('reads completed tasks, finished focus work and habit ticks', () async {
    final fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    final db = fixture.db;
    final tombstones = TombstoneService(db, fixture.sync);
    final tasks = TaskRepository(db, fixture.sync, tombstones);
    final habits = HabitRepository(db, fixture.sync, tombstones);
    final sessions = FocusSessionRepository(db, fixture.sync, tombstones);

    fixture.clock.millis =
        DateTime(2025, 12, 31, 23, 30).millisecondsSinceEpoch;
    final a = await tasks.create(title: 'a');
    await tasks.setStatus(a.id, TaskStatus.completed);
    await tasks.create(title: 'open');
    final h =
        await habits.create(name: 'Read', startDate: LocalDate(2025, 1, 1));
    await habits.complete(h.id, LocalDate(2026, 1, 2));
    await sessions.append(FocusRecord(
      id: 'f',
      kind: FocusPhase.work,
      taskId: null,
      taskTitle: null,
      startedAtMs: 1000,
      endedAtMs: 1000 + 25 * 60000,
      plannedSeconds: 1500,
      actualSeconds: 1500,
      completed: true,
      localDate: LocalDate(2026, 1, 3),
    ));
    await sessions.append(FocusRecord(
      id: 'break',
      kind: FocusPhase.shortBreak,
      taskId: null,
      taskTitle: null,
      startedAtMs: 5000000,
      endedAtMs: 5300000,
      plannedSeconds: 300,
      actualSeconds: 300,
      completed: true,
      localDate: LocalDate(2026, 1, 3),
    ));

    final history = await ProgressHistoryReader(db).read();
    expect(history.tasks.single.date, LocalDate(2025, 12, 31));
    expect(history.tasks.single.hour, 23);
    expect(history.focus.single.minutes, 25);
    expect(history.habits.single.date, LocalDate(2026, 1, 2));
    expect(history.years, [2026, 2025]);
    await db.close();
  });

  test('an empty database is an empty history', () async {
    final fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    final history = await ProgressHistoryReader(fixture.db).read();
    expect(history.isEmpty, isTrue);
    expect(history.years, isEmpty);
    await fixture.db.close();
  });

  test('card dates list the owned cards', () async {
    final fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    final awards = RpgAwardRepository(fixture.db, fixture.sync);
    await awards.recordCard(
      'first_light',
      on: LocalDate(2026, 11, 3),
      at: DateTime(2026, 11, 3, 10),
    );
    expect(await awards.cardDates(), {'first_light': LocalDate(2026, 11, 3)});
    await fixture.db.close();
  });
}
