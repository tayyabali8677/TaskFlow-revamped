/// Property tests for the Merger: the algebra the whole sync design rests on
/// (plan section 4.2). Every case is seeded, so a failure names the seed and
/// replays exactly. Nothing here reads the clock or the environment.
library;

import 'package:test/test.dart';
import 'package:tf_sync/tf_sync.dart';

import 'support/builders.dart';
import 'support/generators.dart';

const int cases = 2000;
const int baseSeed = 20261102;
const merger = Merger();

/// Runs [body] for [cases] seeds. The seed is part of every failure message.
void forSeeds(
  String name,
  void Function(int seed) body, {
  int count = cases,
  int offset = 0,
}) {
  test('$name ($count seeded cases)', () {
    for (var i = 0; i < count; i++) {
      body(baseSeed + offset + i);
    }
  });
}

Set<ConflictRecord> conflictSet(MergeOutcome o) => o.conflicts.toSet();
Set<MergeAnomaly> anomalySet(MergeOutcome o) => o.anomalies.toSet();

void main() {
  final tasks = tasksTable();
  final ledger = ledgerTable();

  for (final mode in GenMode.values) {
    group('algebra, ${mode.name} inputs', () {
      for (final table in [tasks, ledger]) {
        final label = '${table.name}/${mode.name}';

        forSeeds('commutative: merge(a,b) == merge(b,a) [$label]', (seed) {
          final g = Gen(seed, mode: mode);
          final a = g.rowFor(table);
          final b = g.rowFor(table);
          final ab = merger.merge(a, b, table);
          final ba = merger.merge(b, a, table);
          expect(ab.state, ba.state, reason: 'seed $seed');
          expect(conflictSet(ab), conflictSet(ba), reason: 'seed $seed');
          expect(anomalySet(ab), anomalySet(ba), reason: 'seed $seed');
        });

        forSeeds('associative: (a+b)+c == a+(b+c) [$label]', (seed) {
          final g = Gen(seed, mode: mode);
          final a = g.rowFor(table);
          final b = g.rowFor(table);
          final c = g.rowFor(table);
          final left = merger.merge(merger.merge(a, b, table).state, c, table);
          final right = merger.merge(a, merger.merge(b, c, table).state, table);
          expect(left.state, right.state, reason: 'seed $seed');
        });

        forSeeds('three way order does not matter [$label]', (seed) {
          final g = Gen(seed, mode: mode);
          final rows = [g.rowFor(table), g.rowFor(table), g.rowFor(table)];
          RowState fold(List<RowState> order) => order
              .skip(1)
              .fold(order.first, (acc, r) => merger.merge(acc, r, table).state);
          final expected = fold(rows);
          for (final order in [
            [rows[0], rows[2], rows[1]],
            [rows[1], rows[0], rows[2]],
            [rows[1], rows[2], rows[0]],
            [rows[2], rows[0], rows[1]],
            [rows[2], rows[1], rows[0]],
          ]) {
            expect(fold(order), expected, reason: 'seed $seed');
          }
        });

        forSeeds(
            'idempotent: merge(a,a) == a, re-applying changes nothing [$label]',
            (seed) {
          final g = Gen(seed, mode: mode);
          final a = g.rowFor(table);
          final b = g.rowFor(table);
          final self = merger.merge(a, a, table);
          expect(self.state, a, reason: 'seed $seed');
          expect(self.conflicts, isEmpty, reason: 'seed $seed');
          expect(self.anomalies, isEmpty, reason: 'seed $seed');
          final ab = merger.merge(a, b, table).state;
          expect(merger.merge(ab, a, table).state, ab, reason: 'seed $seed');
          expect(merger.merge(ab, b, table).state, ab, reason: 'seed $seed');
          expect(merger.merge(ab, ab, table).state, ab, reason: 'seed $seed');
        });
      }
    });
  }

  group('semantic properties (consistent inputs)', () {
    forSeeds('monotone: no mutable field ever moves backwards', (seed) {
      final g = Gen(seed);
      final a = g.rowFor(tasks);
      final b = g.rowFor(tasks);
      final out = merger.merge(a, b, tasks).state;
      for (final input in [a, b]) {
        for (final e in input.fields.entries) {
          final got = out.fields[e.key];
          expect(got, isNotNull, reason: 'seed $seed ${e.key} dropped');
          expect(
            got!.hlc.compareTo(e.value.hlc),
            greaterThanOrEqualTo(0),
            reason: 'seed $seed ${e.key}',
          );
        }
        expect(
          out.deletedAt.hlc.compareTo(input.deletedAt.hlc),
          greaterThanOrEqualTo(0),
          reason: 'seed $seed deleted_at',
        );
      }
      expect(
          out.hlc, [a.hlc, b.hlc].reduce((x, y) => x.compareTo(y) >= 0 ? x : y),
          reason: 'seed $seed');
    });

    forSeeds('every field value comes from one of the inputs, at the max clock',
        (seed) {
      final g = Gen(seed);
      final a = g.rowFor(tasks);
      final b = g.rowFor(tasks);
      final out = merger.merge(a, b, tasks).state;
      for (final e in out.fields.entries) {
        final fa = a.fields[e.key];
        final fb = b.fields[e.key];
        final best = fa == null
            ? fb!
            : fb == null
                ? fa
                : (fa.hlc.compareTo(fb.hlc) >= 0 ? fa : fb);
        expect(e.value.hlc, best.hlc, reason: 'seed $seed ${e.key}');
        expect(e.value.value, best.value, reason: 'seed $seed ${e.key}');
      }
    });

    forSeeds('different-field concurrent edits both survive', (seed) {
      final g = Gen(seed);
      final origin = g.rowFor(tasks, present: 1);
      final cols = ['title', 'due', 'status'];
      final x = cols[g.nextInt(3)];
      final y = cols[(cols.indexOf(x) + 1 + g.nextInt(2)) % 3];
      // Fresh clocks newer than everything in the origin, on two devices.
      final a = edited(origin, x, 'edit-a', hlc(50 + g.nextInt(5), dev: devA),
          prev: origin.fields[x]!.hlc);
      final b = edited(origin, y, 'edit-b', hlc(50 + g.nextInt(5), dev: devB),
          prev: origin.fields[y]!.hlc, dev: devB);
      for (final out in [
        merger.merge(a, b, tasks),
        merger.merge(b, a, tasks)
      ]) {
        expect(out.state.fields[x]!.value, 'edit-a', reason: 'seed $seed');
        expect(out.state.fields[y]!.value, 'edit-b', reason: 'seed $seed');
      }
    });

    forSeeds('same-field edits: the higher clock wins in both orders', (seed) {
      final g = Gen(seed);
      final origin = g.rowFor(tasks, present: 1);
      final ca = hlc(50 + g.nextInt(3), counter: g.nextInt(2), dev: devA);
      final cb = hlc(50 + g.nextInt(3), counter: g.nextInt(2), dev: devB);
      final a = edited(origin, 'title', 'A', ca);
      final b = edited(origin, 'title', 'B', cb, dev: devB);
      final want = ca.compareTo(cb) > 0 ? 'A' : 'B';
      expect(merger.merge(a, b, tasks).state.fields['title']!.value, want,
          reason: 'seed $seed');
      expect(merger.merge(b, a, tasks).state.fields['title']!.value, want,
          reason: 'seed $seed');
    });

    forSeeds('deleted_at is decided by its own clock, never by field edits',
        (seed) {
      final g = Gen(seed);
      final a = g.rowFor(tasks);
      final b = g.rowFor(tasks);
      final out = merger.merge(a, b, tasks).state;
      final want = a.deletedAt.hlc.compareTo(b.deletedAt.hlc) >= 0 ? a : b;
      expect(out.deletedAt.hlc, want.deletedAt.hlc, reason: 'seed $seed');
      expect(out.deletedAt.value, want.deletedAt.value, reason: 'seed $seed');
    });

    forSeeds('a later edit never revives, a later explicit revive always does',
        (seed) {
      final g = Gen(seed);
      final origin = g.rowFor(tasks, present: 1);
      final gone = deleted(origin, hlc(20 + g.nextInt(5)), when: 777);
      final later = hlc(40 + g.nextInt(5), dev: devB);
      final edit = edited(origin, 'title', 'late edit', later, dev: devB);
      final noRevive = merger.merge(gone, edit, tasks).state;
      expect(noRevive.isDeleted, isTrue, reason: 'seed $seed');
      expect(noRevive.fields['title']!.value, 'late edit',
          reason: 'seed $seed');
      final revive = RowState(
        table: origin.table,
        id: origin.id,
        fields: origin.fields,
        deletedAt: FieldValue(null, hlc(60 + g.nextInt(5), dev: devC),
            prev: gone.deletedAt.hlc),
        updatedAt: 9,
        lastDeviceId: devC,
      );
      expect(
          merger
              .merge(merger.merge(gone, edit, tasks).state, revive, tasks)
              .state
              .isDeleted,
          isFalse,
          reason: 'seed $seed');
      expect(merger.merge(revive, gone, tasks).state.isDeleted, isFalse,
          reason: 'seed $seed');
    });

    forSeeds('row metadata follows the newest write', (seed) {
      final g = Gen(seed);
      final a = g.rowFor(tasks);
      final b = g.rowFor(tasks);
      final out = merger.merge(a, b, tasks).state;
      // In consistent mode metadata is a function of the newest clock, so the
      // winner is whichever input holds the newest one.
      final winner = a.hlc.compareTo(b.hlc) >= 0 ? a : b;
      expect(out.updatedAt, winner.updatedAt, reason: 'seed $seed');
      expect(out.lastDeviceId, winner.lastDeviceId, reason: 'seed $seed');
    });

    forSeeds('long text: the loser is live, or in a conflict, or an ancestor',
        (seed) {
      final g = Gen(seed);
      final a = g.rowFor(tasks, present: 1);
      final b = g.rowFor(tasks, present: 1);
      final out = merger.merge(a, b, tasks);
      final fa = a.fields['notes']!;
      final fb = b.fields['notes']!;
      final live = out.state.fields['notes']!;
      for (final (mine, theirs) in [(fa, fb), (fb, fa)]) {
        if (mine.value == live.value) continue;
        final ancestor = live.prev == mine.hlc;
        final recorded = out.conflicts.any(
          (c) =>
              c.column == 'notes' &&
              c.lostValue == mine.value &&
              c.lostHlc == mine.hlc,
        );
        expect(
          ancestor || recorded,
          isTrue,
          reason: 'seed $seed: ${mine.value} (${mine.hlc}) lost without trace, '
              'kept ${theirs.value}',
        );
      }
      // Only long text columns ever produce conflicts.
      expect(out.conflicts.every((c) => c.column == 'notes'), isTrue,
          reason: 'seed $seed');
    });

    forSeeds('a sequential long text edit never reports a conflict', (seed) {
      final g = Gen(seed);
      final origin = g.rowFor(tasks, present: 1);
      final first = hlc(30 + g.nextInt(5), dev: devA);
      final second = hlc(40 + g.nextInt(5), dev: devB);
      final a = edited(origin, 'notes', 'v2', first,
          prev: origin.fields['notes']!.hlc);
      final b = edited(a, 'notes', 'v3', second, prev: first, dev: devB);
      expect(merger.merge(a, b, tasks).conflicts, isEmpty,
          reason: 'seed $seed');
      expect(merger.merge(b, a, tasks).conflicts, isEmpty,
          reason: 'seed $seed');
    });
  });

  group('ledger rows', () {
    forSeeds('a money-bearing column never changes once written', (seed) {
      final g = Gen(seed);
      final a = g.rowFor(ledger);
      // Tamper with the other side: same row, different money facts, newer.
      final fields = {
        ...g.rowFor(ledger).fields,
        'amount_minor':
            FieldValue(g.nextInt(100000), hlc(9 + g.nextInt(5), dev: devB)),
        'account_id':
            FieldValue('acc-${g.nextInt(4)}', hlc(9 + g.nextInt(5), dev: devB)),
      };
      final b = RowState(
        table: 'ledger',
        id: a.id,
        fields: fields,
        deletedAt: a.deletedAt,
        updatedAt: 5,
        lastDeviceId: devB,
      );
      for (final out in [
        merger.merge(a, b, ledger),
        merger.merge(b, a, ledger)
      ]) {
        for (final c in ['amount_minor', 'account_id']) {
          expect(out.state.fields[c]!.value, a.fields[c]!.value,
              reason: 'seed $seed $c');
          expect(out.state.fields[c]!.hlc, a.fields[c]!.hlc,
              reason: 'seed $seed $c');
        }
      }
    });

    forSeeds('identical money facts never raise an anomaly', (seed) {
      final g = Gen(seed);
      final a = g.rowFor(ledger);
      final b = g.rowFor(ledger);
      expect(merger.merge(a, b, ledger).anomalies, isEmpty,
          reason: 'seed $seed');
    });
  });
}
