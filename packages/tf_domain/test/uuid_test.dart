/// Tests for `docs/specs/04-SYNC-READINESS.md` sections 4.1, 4.2 and 7.
///
/// The version-5 expectations are **golden vectors produced by an independent
/// implementation** (CPython's `uuid.uuid5`), not by reading this code back to
/// itself. That distinction matters more here than anywhere else in the
/// package: a deterministic id is only useful if it is genuinely deterministic
/// across implementations, and a test that asserts "our SHA-1 agrees with our
/// SHA-1" would pass just as happily with the name and namespace concatenated
/// in the wrong order.
library;

import 'dart:math';

import 'package:tf_domain/tf_domain.dart';
import 'package:test/test.dart';

void main() {
  group('Uuid.v5 against independent golden vectors', () {
    // RFC 9562's own DNS namespace, cross-checked with CPython.
    final dns = Uuid.parse('6ba7b810-9dad-11d1-80b4-00c04fd430c8');

    test('matches CPython for the RFC DNS namespace', () {
      expect(
        Uuid.v5(dns, 'www.example.com').toString(),
        '2ed6657d-e927-568b-95e1-2665a8aea6a2',
      );
      expect(
        Uuid.v5(dns, 'python.org').toString(),
        '886313e1-3b8a-5372-9b90-0c9aee199e5d',
      );
    });

    test('matches CPython for TaskFlow table namespaces', () {
      expect(
        NaturallyKeyedTable.habitCompletions.namespace.toString(),
        '3268e733-381f-5991-8115-700ddd9fee9c',
      );
      expect(
        NaturallyKeyedTable.recurrenceOverrides.namespace.toString(),
        '4ecb0ee1-b18f-5335-b8b5-0a42b9a54a11',
      );
      expect(
        NaturallyKeyedTable.budgets.namespace.toString(),
        '61069361-5dca-5ba6-b163-90273afc57dc',
      );
    });

    test('matches CPython for derived row ids', () {
      expect(
        habitCompletionId(
          '3f2a9c1e-0000-7000-8000-000000000001',
          LocalDate.parse('2026-03-03'),
        ).toString(),
        '11d29df5-5368-567f-8812-067ff9d60af5',
      );
      expect(
        recurrenceOverrideId(
          '11111111-2222-7333-8444-555555555555',
          LocalDate.parse('2026-01-31'),
        ).toString(),
        '0630cf5c-4287-5ff6-b7e1-e8a6c9bf6e5c',
      );
    });

    test('encodes non-ASCII names the same way CPython does', () {
      // The hand-rolled UTF-8 encoder is the only place this could diverge, and
      // a habit named in Urdu or with an emoji is entirely ordinary input.
      final ns = NaturallyKeyedTable.habitCompletions.namespace;
      expect(
        Uuid.v5(ns, 'ünïcødé|2026-03-03').toString(),
        'bd6ec591-3ef0-51a1-87a9-b60c5098fb44',
      );
      expect(
        Uuid.v5(ns, '🔥|2026-03-03').toString(),
        '3a89d805-01f7-5c16-912c-b4b9b7bd54ad',
      );
    });

    test('sets the version and variant bits', () {
      final id = Uuid.v5(dns, 'anything');
      expect(id.version, 5);
      expect(id.bytes[8] & 0xC0, 0x80, reason: 'RFC variant is 0b10');
    });
  });

  group('deterministic ids', () {
    test('two devices derive the same id for the same fact', () {
      // The entire point of section 7. Neither device has seen the other.
      final deviceA = habitCompletionId(
        'habit-1',
        LocalDate.parse('2026-03-03'),
      );
      final deviceB = habitCompletionId(
        'habit-1',
        LocalDate.parse('2026-03-03'),
      );
      expect(deviceA, deviceB);
    });

    test('different facts derive different ids', () {
      final monday = habitCompletionId('h', LocalDate.parse('2026-03-02'));
      final tuesday = habitCompletionId('h', LocalDate.parse('2026-03-03'));
      final otherHabit = habitCompletionId('h2', LocalDate.parse('2026-03-02'));
      expect({monday, tuesday, otherHabit}, hasLength(3));
    });

    test('the same natural key in two tables does not collide', () {
      // Without per-table namespaces, completing habit 7 today and skipping it
      // today would be the same row.
      final completion = habitCompletionId('h7', LocalDate.parse('2026-03-03'));
      final skip = habitSkipId('h7', LocalDate.parse('2026-03-03'));
      expect(completion, isNot(skip));
    });

    test('a task-tag membership id is v5, stable and pair-specific', () {
      final id = taskTagId('task-1', 'tag-1');
      expect(id.version, 5);
      expect(taskTagId('task-1', 'tag-1'), id);
      expect(taskTagId('tag-1', 'task-1'), isNot(id));
      expect(taskTagId('task-1', 'tag-2'), isNot(id));
      // Frozen: changing this rewrites every membership id on every device.
      expect(id.toString(), '45291cad-8aa8-5e51-b2b4-4d524ff7944d');
    });

    test('a separator inside a key component is rejected', () {
      // ['a|b', 'c'] and ['a', 'b|c'] both join to 'a|b|c'. Allowing that would
      // silently merge two distinct facts onto one row.
      expect(
        () => deterministicId(NaturallyKeyedTable.budgets, [
          'groceries|food',
          '2026-03',
        ]),
        throwsArgumentError,
      );
    });

    test('an empty key component is rejected', () {
      expect(
        () => deterministicId(NaturallyKeyedTable.budgets, ['', '2026-03']),
        throwsArgumentError,
      );
    });

    test('the wrong number of key parts is rejected', () {
      expect(
        () => deterministicId(NaturallyKeyedTable.moodLogs, ['a', 'b']),
        throwsArgumentError,
      );
      expect(
        () => deterministicId(NaturallyKeyedTable.budgets, ['a']),
        throwsArgumentError,
      );
    });

    test('every naturally-keyed table has a distinct namespace', () {
      final namespaces = NaturallyKeyedTable.values
          .map((t) => t.namespace)
          .toSet();
      expect(namespaces, hasLength(NaturallyKeyedTable.values.length));
    });

    test('section 7 lists these tables and this covers them', () {
      // A guard against a table being dropped from the enum during a refactor.
      expect(
        NaturallyKeyedTable.values.map((t) => t.tableName).toSet(),
        containsAll(<String>[
          'habit_completions',
          'routine_logs',
          'recurrence_overrides',
          'budgets',
          'mood_logs',
          'sleep_logs',
          'rpg_program_days',
          'badges',
          'rpg_cards',
        ]),
      );
    });
  });

  group('Uuid.v7', () {
    test('encodes the millisecond in the leading 48 bits', () {
      final at = DateTime.fromMillisecondsSinceEpoch(0x0193C4E8A1F0);
      final id = Uuid.v7(at: at);
      expect(id.v7Timestamp, 0x0193C4E8A1F0);
      expect(id.toString().startsWith('0193c4e8-a1f0-'), isTrue);
    });

    test('is version 7 with the RFC variant', () {
      final id = Uuid.v7();
      expect(id.version, 7);
      expect(id.bytes[8] & 0xC0, 0x80);
    });

    test('sorts by creation time, which is why it is not v4', () {
      // The property that buys B-tree locality on insert.
      final ids = <Uuid>[];
      for (var ms = 0; ms < 200; ms++) {
        ids.add(
          Uuid.v7(at: DateTime.fromMillisecondsSinceEpoch(1e12.toInt() + ms)),
        );
      }
      final shuffled = [...ids]..shuffle(Random(7));
      shuffled.sort();
      expect(shuffled, ids);
    });

    test('string order equals byte order', () {
      // `ORDER BY id` in SQLite compares text, not bytes, so the two must agree
      // or the index returns the wrong sequence.
      final ids = List.generate(
        200,
        (i) =>
            Uuid.v7(at: DateTime.fromMillisecondsSinceEpoch(1e12.toInt() + i)),
      )..shuffle(Random(11));

      final byBytes = [...ids]..sort();
      final byString = [...ids]
        ..sort((a, b) => a.toString().compareTo(b.toString()));
      expect(byString, byBytes);
    });

    test('does not collide across a large batch in one millisecond', () {
      final at = DateTime.fromMillisecondsSinceEpoch(1700000000000);
      final ids = List.generate(20000, (_) => Uuid.v7(at: at)).toSet();
      expect(ids, hasLength(20000));
    });

    test('rejects a pre-epoch timestamp rather than wrapping it', () {
      expect(
        () => Uuid.v7(at: DateTime.fromMillisecondsSinceEpoch(-1)),
        throwsArgumentError,
      );
    });
  });

  group('parsing', () {
    test('round trips', () {
      const text = '0193c4e8-a1f0-7abc-8def-0123456789ab';
      expect(Uuid.parse(text).toString(), text);
    });

    test('rejects uppercase rather than normalising it', () {
      // Same rule as Hlc, for the same reason: these are TEXT columns compared
      // under COLLATE BINARY, so 'A' and 'a' are different ids in SQL while
      // looking identical in a debugger.
      expect(
        () => Uuid.parse('0193C4E8-A1F0-7ABC-8DEF-0123456789AB'),
        throwsFormatException,
      );
    });

    test('rejects the wrong length', () {
      expect(
        () => Uuid.parse('0193c4e8-a1f0-7abc-8def-0123456789a'),
        throwsFormatException,
      );
      expect(() => Uuid.parse(''), throwsFormatException);
    });

    test('rejects misplaced hyphens', () {
      expect(
        () => Uuid.parse('0193c4e8a-1f0-7abc-8def-0123456789ab'),
        throwsFormatException,
      );
    });

    test('rejects non-hex characters', () {
      expect(
        () => Uuid.parse('0193c4e8-a1f0-7abc-8def-0123456789az'),
        throwsFormatException,
      );
    });

    test('rejects the wrong byte count', () {
      expect(() => Uuid.fromBytes(List.filled(15, 0)), throwsArgumentError);
      expect(() => Uuid.fromBytes(List.filled(17, 0)), throwsArgumentError);
    });

    test('equality is by value', () {
      const text = '0193c4e8-a1f0-7abc-8def-0123456789ab';
      expect(Uuid.parse(text), Uuid.parse(text));
      expect(Uuid.parse(text).hashCode, Uuid.parse(text).hashCode);
      expect({Uuid.parse(text), Uuid.parse(text)}, hasLength(1));
    });

    test('a timestamp is only readable from a v7 value', () {
      expect(() => Uuid.v5(Uuid.nil, 'x').v7Timestamp, throwsStateError);
    });
  });

  group('DeviceId', () {
    test('produces a 16-character lowercase hex discriminator', () {
      final id = DeviceId.generate();
      expect(id.hlcDiscriminator, hasLength(16));
      expect(RegExp(r'^[0-9a-f]{16}$').hasMatch(id.hlcDiscriminator), isTrue);
    });

    test('the discriminator is accepted by Hlc', () {
      // The contract between the two types. If this breaks, every write fails.
      final device = DeviceId.generate();
      final clock = HlcClock(deviceId: device.hlcDiscriminator);
      expect(clock.issue().toString(), hasLength(34));
    });

    test('is stable across reparsing', () {
      final original = DeviceId.generate();
      final restored = DeviceId.parse(original.toString());
      expect(restored, original);
      expect(restored.hlcDiscriminator, original.hlcDiscriminator);
    });

    test('two devices created in the same millisecond still differ', () {
      // The reason the discriminator comes from the low 64 bits. The high bits
      // of a v7 UUID are a timestamp, so they would be nearly identical here.
      final discriminators = <String>{};
      for (var i = 0; i < 1000; i++) {
        discriminators.add(DeviceId.generate().hlcDiscriminator);
      }
      expect(discriminators, hasLength(1000));
    });
  });

  group('SyncClass', () {
    test('only local-only and derived tables stay on one device', () {
      for (final syncClass in SyncClass.values) {
        final expected =
            syncClass != SyncClass.localOnly && syncClass != SyncClass.derived;
        expect(syncClass.replicates, expected, reason: syncClass.name);
      }
    });

    test('everything that replicates needs a tombstone', () {
      // A physical delete of a replicating row leaves the other device no
      // evidence, so the row returns on the next merge.
      for (final syncClass in SyncClass.values) {
        expect(syncClass.requiresTombstone, syncClass.replicates);
      }
    });
  });
}
