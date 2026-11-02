import 'package:test/test.dart';
import 'package:tf_sync/tf_sync.dart';

import 'support/builders.dart';

void main() {
  const merger = Merger();
  final tasks = tasksTable();
  final ledger = ledgerTable();

  RowState base() => row(
        at: hlc(1),
        values: {
          'title': 'Write report',
          'due': '2026-11-05',
          'status': 'open',
          'notes': 'first draft',
        },
      );

  group('guards', () {
    test('refuses rows of another table or id', () {
      expect(
        () => merger.merge(base(), row(table: 'other', at: hlc(1)), tasks),
        throwsArgumentError,
      );
      expect(
        () => merger.merge(base(), row(id: 't2', at: hlc(1)), tasks),
        throwsArgumentError,
      );
    });

    test('refuses a disabled table', () {
      final off = TableDescriptor(
        name: 'tasks',
        syncClass: SyncClass.localOnly,
        columns: const ['title'],
        enabled: false,
      );
      expect(() => merger.merge(base(), base(), off), throwsStateError);
    });
  });

  group('class 1 field level last writer wins', () {
    test('different fields edited on two devices both survive', () {
      final a =
          edited(base(), 'title', 'Write the report', hlc(5), prev: hlc(1));
      final b = edited(
        base(),
        'due',
        '2026-11-09',
        hlc(6, dev: devB),
        prev: hlc(1),
        dev: devB,
      );
      for (final out in [
        merger.merge(a, b, tasks),
        merger.merge(b, a, tasks)
      ]) {
        expect(out.state.fields['title']!.value, 'Write the report');
        expect(out.state.fields['due']!.value, '2026-11-09');
        expect(out.conflicts, isEmpty);
        expect(out.anomalies, isEmpty);
      }
    });

    test('same field: the higher hlc wins in both orders', () {
      final a = edited(base(), 'title', 'A', hlc(5), prev: hlc(1));
      final b = edited(base(), 'title', 'B', hlc(5, counter: 1), prev: hlc(1));
      expect(merger.merge(a, b, tasks).state.fields['title']!.value, 'B');
      expect(merger.merge(b, a, tasks).state.fields['title']!.value, 'B');
    });

    test('a tie on time and counter is broken by the device discriminator', () {
      final a = edited(base(), 'title', 'A', hlc(5, dev: devA), prev: hlc(1));
      final b = edited(
        base(),
        'title',
        'B',
        hlc(5, dev: devB),
        prev: hlc(1),
        dev: devB,
      );
      expect(merger.merge(a, b, tasks).state.fields['title']!.value, 'B');
      expect(merger.merge(b, a, tasks).state.fields['title']!.value, 'B');
    });

    test('a clock far in the past never beats a later write', () {
      final a = edited(base(), 'status', 'done', hlc(50), prev: hlc(1));
      final b =
          edited(base(), 'status', 'open', hlc(3), prev: hlc(1), dev: devB);
      expect(merger.merge(a, b, tasks).state.fields['status']!.value, 'done');
    });

    test('row hlc after a merge is the maximum field clock', () {
      final a = edited(base(), 'title', 'A', hlc(5), prev: hlc(1));
      final b = edited(base(), 'due', 'D', hlc(9, dev: devB), dev: devB);
      expect(merger.merge(a, b, tasks).state.hlc, hlc(9, dev: devB));
    });

    test('updated_at and last_device_id come from the newest write', () {
      final a = edited(base(), 'title', 'A', hlc(5), updatedAt: 111, dev: devA);
      final b = edited(
        base(),
        'due',
        'D',
        hlc(9, dev: devB),
        updatedAt: 222,
        dev: devB,
      );
      for (final s in [
        merger.merge(a, b, tasks).state,
        merger.merge(b, a, tasks).state,
      ]) {
        expect(s.updatedAt, 222);
        expect(s.lastDeviceId, devB);
      }
    });

    test('a field known to only one side is carried over', () {
      final a = row(at: hlc(1), values: {'title': 'T'});
      final b = row(at: hlc(2, dev: devB), values: {'due': 'D'});
      final out = merger.merge(a, b, tasks).state;
      expect(out.fields.keys, ['due', 'title']);
    });

    test('merging a state with itself changes nothing', () {
      final out = merger.merge(base(), base(), tasks);
      expect(out.state, base());
      expect(out.conflicts, isEmpty);
      expect(out.anomalies, isEmpty);
    });
  });

  group('tombstones', () {
    test('a concurrent edit with a higher hlc does not revive a delete', () {
      final gone = deleted(base(), hlc(10), dev: devA);
      final edit = edited(base(), 'title', 'Edited', hlc(20, dev: devB),
          prev: hlc(1), dev: devB);
      for (final out in [
        merger.merge(gone, edit, tasks),
        merger.merge(edit, gone, tasks),
      ]) {
        expect(out.state.isDeleted, isTrue);
        expect(out.state.deletedAt.hlc, hlc(10));
        // The edit is kept in the tombstoned row, so a restore shows it.
        expect(out.state.fields['title']!.value, 'Edited');
      }
    });

    test('an explicit revive with a higher hlc undeletes', () {
      final gone = deleted(base(), hlc(10));
      final revived = RowState(
        table: 'tasks',
        id: 't1',
        fields: base().fields,
        deletedAt: FieldValue(null, hlc(30, dev: devB), prev: hlc(10)),
        updatedAt: 3000,
        lastDeviceId: devB,
      );
      for (final out in [
        merger.merge(gone, revived, tasks),
        merger.merge(revived, gone, tasks),
      ]) {
        expect(out.state.isDeleted, isFalse);
      }
    });

    test('a stale revive loses to a later delete', () {
      final revived = RowState(
        table: 'tasks',
        id: 't1',
        fields: base().fields,
        deletedAt: FieldValue(null, hlc(5), prev: hlc(1)),
        updatedAt: 1,
        lastDeviceId: devA,
      );
      final gone = deleted(base(), hlc(10));
      expect(merger.merge(revived, gone, tasks).state.isDeleted, isTrue);
    });

    test('two deletes keep the later tombstone time', () {
      final a = deleted(base(), hlc(10), when: 100);
      final b = deleted(base(), hlc(12, dev: devB), when: 200, dev: devB);
      final out = merger.merge(a, b, tasks).state;
      expect(out.deletedAt.value, 200);
    });
  });

  group('class 6 long text', () {
    test('concurrent edits keep the loser text in a conflict record', () {
      final a = edited(base(), 'notes', 'my version', hlc(5), prev: hlc(1));
      final b = edited(
        base(),
        'notes',
        'their version',
        hlc(7, dev: devB),
        prev: hlc(1),
        dev: devB,
      );
      for (final out in [
        merger.merge(a, b, tasks),
        merger.merge(b, a, tasks)
      ]) {
        expect(out.state.fields['notes']!.value, 'their version');
        expect(out.conflicts, hasLength(1));
        final c = out.conflicts.single;
        expect(c.table, 'tasks');
        expect(c.rowId, 't1');
        expect(c.column, 'notes');
        expect(c.lostValue, 'my version');
        expect(c.lostHlc, hlc(5));
        expect(c.keptHlc, hlc(7, dev: devB));
        expect(c.lostDevice, devA);
      }
    });

    test('a sequential edit is not a conflict', () {
      final a = edited(base(), 'notes', 'v2', hlc(5), prev: hlc(1));
      final b =
          edited(a, 'notes', 'v3', hlc(8, dev: devB), prev: hlc(5), dev: devB);
      final out = merger.merge(a, b, tasks);
      expect(out.state.fields['notes']!.value, 'v3');
      expect(out.conflicts, isEmpty);
    });

    test('identical text on both sides is not a conflict', () {
      final a = edited(base(), 'notes', 'same', hlc(5), prev: hlc(1));
      final b = edited(base(), 'notes', 'same', hlc(6, dev: devB),
          prev: hlc(1), dev: devB);
      expect(merger.merge(a, b, tasks).conflicts, isEmpty);
    });

    test('a short field is plain last writer wins, never a conflict', () {
      final a = edited(base(), 'title', 'A', hlc(5), prev: hlc(1));
      final b = edited(base(), 'title', 'B', hlc(6, dev: devB),
          prev: hlc(1), dev: devB);
      expect(merger.merge(a, b, tasks).conflicts, isEmpty);
    });

    test('a delta that skipped a version may over-report but never loses', () {
      // b was written on top of a version a never saw, but a's value is still
      // reported: an extra recoverable entry, never a missing one.
      final a = edited(base(), 'notes', 'a', hlc(5), prev: hlc(1));
      final b = edited(base(), 'notes', 'b', hlc(9, dev: devB),
          prev: hlc(4, dev: devB), dev: devB);
      final out = merger.merge(a, b, tasks);
      expect(out.conflicts.single.lostValue, 'a');
    });
  });

  group('class 2 append only', () {
    RowState entry() => row(
          table: 'ledger',
          id: 'l1',
          at: hlc(1),
          values: {
            'amount_minor': 12500,
            'account_id': 'acc-1',
            'category': 'food',
            'memo': 'lunch',
          },
        );

    test('the same entry twice is a no-op', () {
      final out = merger.merge(entry(), entry(), ledger);
      expect(out.state, entry());
      expect(out.anomalies, isEmpty);
    });

    test('annotation and classification fields merge per field', () {
      final a = edited(entry(), 'category', 'groceries', hlc(5), prev: hlc(1));
      final b = edited(entry(), 'memo', 'team lunch', hlc(6, dev: devB),
          prev: hlc(1), dev: devB);
      final out = merger.merge(a, b, ledger);
      expect(out.state.fields['category']!.value, 'groceries');
      expect(out.state.fields['memo']!.value, 'team lunch');
      expect(out.anomalies, isEmpty);
    });

    test('a remote change to a money-bearing column is refused and flagged',
        () {
      final tampered =
          edited(entry(), 'amount_minor', 99999, hlc(50, dev: devB), dev: devB);
      for (final out in [
        merger.merge(entry(), tampered, ledger),
        merger.merge(tampered, entry(), ledger),
      ]) {
        expect(out.state.fields['amount_minor']!.value, 12500);
        expect(out.state.fields['amount_minor']!.hlc, hlc(1));
        expect(out.anomalies, hasLength(1));
        final an = out.anomalies.single;
        expect(an.kind, AnomalyKind.immutableChanged);
        expect(an.column, 'amount_minor');
        expect(an.rowId, 'l1');
      }
    });

    test('the first written money fact wins even if the other clock is older',
        () {
      // Whichever side holds the earlier clock is the original fact.
      final early = edited(entry(), 'account_id', 'acc-2', hlc(0), dev: devB);
      final out = merger.merge(entry(), early, ledger);
      expect(out.state.fields['account_id']!.value, 'acc-2');
      expect(out.anomalies.single.kind, AnomalyKind.immutableChanged);
    });

    test('a supersession marker fork keeps the later clock as current', () {
      // supersession links would be ordinary columns on real ledger tables
      final table = TableDescriptor(
        name: 'ledger',
        syncClass: SyncClass.appendOnly,
        columns: const ['amount_minor', 'superseded_by_id'],
        immutableColumns: const ['amount_minor'],
      );
      RowState orig(String by, String clock, String dev) => row(
            table: 'ledger',
            id: 'l1',
            at: hlc(1),
            values: {'amount_minor': 100},
            fields: {'superseded_by_id': FieldValue(by, clock)},
          );
      final a = orig('fix-a', hlc(5), devA);
      final b = orig('fix-b', hlc(6, dev: devB), devB);
      expect(
        merger.merge(a, b, table).state.fields['superseded_by_id']!.value,
        'fix-b',
      );
      expect(
        merger.merge(b, a, table).state.fields['superseded_by_id']!.value,
        'fix-b',
      );
    });
  });

  group('class 4 and 5', () {
    test('a membership row is created, removed and re-added by delete clocks',
        () {
      final member = TableDescriptor(
        name: 'task_tags',
        syncClass: SyncClass.setMembership,
        columns: const ['task_id', 'tag_id'],
        parents: const [],
      );
      RowState m(FieldValue del) => RowState(
            table: 'task_tags',
            id: 'tt1',
            fields: {
              'task_id': FieldValue('t1', hlc(1)),
              'tag_id': FieldValue('g1', hlc(1)),
            },
            deletedAt: del,
            updatedAt: 1,
            lastDeviceId: devA,
          );
      final added = m(FieldValue(null, hlc(1)));
      final removed = m(FieldValue(100, hlc(5), prev: hlc(1)));
      final readded = m(FieldValue(null, hlc(9, dev: devB), prev: hlc(5)));
      expect(merger.merge(added, removed, member).state.isDeleted, isTrue);
      expect(
        merger
            .merge(merger.merge(added, removed, member).state, readded, member)
            .state
            .isDeleted,
        isFalse,
      );
      // Concurrent add and remove: the later clock wins on every replica.
      final lateAdd = m(FieldValue(null, hlc(7), prev: hlc(1)));
      expect(merger.merge(lateAdd, removed, member).state.isDeleted, isFalse);
      expect(merger.merge(removed, lateAdd, member).state.isDeleted, isFalse);
    });

    test('a singleton merges like class 1', () {
      final s = TableDescriptor(
        name: 'settings',
        syncClass: SyncClass.singleton,
        columns: const ['theme', 'week_start'],
      );
      final a = row(
          table: 'settings',
          id: 'only',
          at: hlc(1),
          values: {'theme': 'dark', 'week_start': 1});
      final b = edited(a, 'week_start', 0, hlc(4, dev: devB), dev: devB);
      final c = edited(a, 'theme', 'light', hlc(3));
      final out = merger.merge(b, c, s).state;
      expect(out.fields['theme']!.value, 'light');
      expect(out.fields['week_start']!.value, 0);
    });
  });

  group('anomalies', () {
    test(
        'two writes claiming one clock with different values are flagged and still deterministic',
        () {
      final a = edited(base(), 'title', 'X', hlc(5), prev: hlc(1));
      final b = edited(base(), 'title', 'Y', hlc(5), prev: hlc(1));
      final ab = merger.merge(a, b, tasks);
      final ba = merger.merge(b, a, tasks);
      expect(ab.state, ba.state);
      expect(ab.anomalies.single.kind, AnomalyKind.clockCollision);
      expect(ab.anomalies.single.column, 'title');
    });

    test('equal clock and equal value with different prev takes the later prev',
        () {
      final a = edited(base(), 'title', 'X', hlc(5), prev: hlc(1));
      final b = edited(base(), 'title', 'X', hlc(5), prev: hlc(3));
      expect(merger.merge(a, b, tasks).state.fields['title']!.prev, hlc(3));
      expect(merger.merge(b, a, tasks).state.fields['title']!.prev, hlc(3));
      expect(merger.merge(a, b, tasks).anomalies, isEmpty);
    });
  });
}
