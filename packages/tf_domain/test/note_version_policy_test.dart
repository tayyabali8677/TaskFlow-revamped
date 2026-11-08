import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

String body(String text) => deltaFromPlainText(text);

const minute = 60 * 1000;
const day = 24 * 60 * minute;
const t0 = 1700000000000;

LastVersion last(String text, {int at = t0}) =>
    LastVersion(savedAt: at, body: body(text));

void main() {
  group('shouldSnapshot', () {
    test('first save of a note always snapshots', () {
      expect(
        VersionPolicy.shouldSnapshot(
          newBody: body('hi'),
          nowMillis: t0,
          reason: VersionReason.autosave,
        ),
        isTrue,
      );
    });

    test('an unchanged body never snapshots, whatever the reason', () {
      for (final reason in VersionReason.values) {
        expect(
          VersionPolicy.shouldSnapshot(
            newBody: body('same'),
            nowMillis: t0 + day,
            reason: reason,
            last: last('same'),
          ),
          isFalse,
          reason: reason.name,
        );
      }
    });

    test('a small recent edit does not snapshot', () {
      expect(
        VersionPolicy.shouldSnapshot(
          newBody: body('hello there'),
          nowMillis: t0 + 4 * minute,
          reason: VersionReason.autosave,
          last: last('hello'),
        ),
        isFalse,
      );
    });

    test('older than five minutes snapshots; exactly five does not', () {
      bool at(int offset) => VersionPolicy.shouldSnapshot(
        newBody: body('b'),
        nowMillis: t0 + offset,
        reason: VersionReason.autosave,
        last: last('a'),
      );
      expect(at(5 * minute), isFalse);
      expect(at(5 * minute + 1), isTrue);
    });

    test('400 changed characters snapshot at once; 399 do not', () {
      bool with_(int n) => VersionPolicy.shouldSnapshot(
        newBody: body('x' * n),
        nowMillis: t0 + minute,
        reason: VersionReason.autosave,
        last: last(''),
      );
      expect(with_(399), isFalse);
      expect(with_(400), isTrue);
    });

    test('manual and pre_restore snapshot regardless of time and size', () {
      for (final reason in [VersionReason.manual, VersionReason.preRestore]) {
        expect(
          VersionPolicy.shouldSnapshot(
            newBody: body('b'),
            nowMillis: t0 + 1,
            reason: reason,
            last: last('a'),
          ),
          isTrue,
        );
      }
    });

    test('a conflict loser that differs is always kept', () {
      expect(
        VersionPolicy.shouldSnapshot(
          newBody: body('b'),
          nowMillis: t0 + 1,
          reason: VersionReason.conflictLoser,
          last: last('a'),
        ),
        isTrue,
      );
    });

    test('a formatting-only change snapshots by time, not by size', () {
      final plain = body('word');
      const bold =
          '[{"insert":"word","attributes":{"bold":true}},'
          '{"insert":"\\n"}]';
      expect(VersionPolicy.changedChars(plain, bold), 0);
      expect(
        VersionPolicy.shouldSnapshot(
          newBody: bold,
          nowMillis: t0 + minute,
          reason: VersionReason.autosave,
          last: LastVersion(savedAt: t0, body: plain),
        ),
        isFalse,
      );
    });
  });

  group('changedChars', () {
    int c(String a, String b) => VersionPolicy.changedChars(body(a), body(b));

    test('insertion, deletion and replacement', () {
      expect(c('abc', 'abcdef'), 3);
      expect(c('abcdef', 'abc'), 3);
      expect(c('abc', 'xyz'), 3);
      expect(c('', ''), 0);
    });

    test('the larger side counts, not the sum', () {
      expect(c('a' * 400, 'b' * 400), 400);
      expect(c('hello world', 'hello brave new world'), 10);
    });

    test('common prefix and suffix are ignored', () {
      expect(c('start middle end', 'start MIDDLE end'), 6);
    });

    test('counts code points, not UTF-16 units', () {
      expect(c('', '😀😀'), 2);
    });

    test('works on bodies that are not valid Delta', () {
      expect(VersionPolicy.changedChars('raw old', 'raw new'), 3);
    });
  });

  group('retention', () {
    VersionStub v(
      String id,
      int ageDays, {
      VersionReason reason = VersionReason.autosave,
      int extra = 0,
    }) => VersionStub(
      id: id,
      savedAt: t0 - ageDays * day - extra,
      reason: reason,
    );

    test('nothing to remove for a small recent history', () {
      expect(
        VersionPolicy.planRetention([
          v('a', 0),
          v('b', 1),
          v('c', 29),
        ], nowMillis: t0),
        isEmpty,
      );
    });

    test('beyond 30 days only the newest of each day survives', () {
      // Same UTC day, 40 days old: ids x (newest), y, z.
      const base = (t0 ~/ day) * day - 40 * day;
      final versions = [
        const VersionStub(
          id: 'x',
          savedAt: base + 20 * 60 * minute,
          reason: VersionReason.autosave,
        ),
        const VersionStub(
          id: 'y',
          savedAt: base + 10 * 60 * minute,
          reason: VersionReason.autosave,
        ),
        const VersionStub(
          id: 'z',
          savedAt: base + 1 * 60 * minute,
          reason: VersionReason.manual,
        ),
        const VersionStub(
          id: 'w',
          savedAt: base - 5 * 60 * minute,
          reason: VersionReason.autosave,
        ),
      ];
      // w is on the previous day, so it survives.
      expect(VersionPolicy.planRetention(versions, nowMillis: t0), ['z', 'y']);
    });

    test('the day boundary follows the offset', () {
      const midnight = (t0 ~/ day) * day - 40 * day;
      final versions = [
        const VersionStub(
          id: 'late',
          savedAt: midnight + 23 * 60 * minute,
          reason: VersionReason.autosave,
        ),
        const VersionStub(
          id: 'early',
          savedAt: midnight + 21 * 60 * minute,
          reason: VersionReason.autosave,
        ),
      ];
      expect(VersionPolicy.planRetention(versions, nowMillis: t0), ['early']);
      expect(
        VersionPolicy.planRetention(
          versions,
          nowMillis: t0,
          utcOffsetMinutes: 120,
        ),
        isEmpty,
        reason: '23:00 UTC is already the next local day at UTC+2',
      );
    });

    test('the cap keeps the newest 100', () {
      final versions = [
        for (var i = 0; i < 130; i++) v('v$i', 0, extra: i * 1000),
      ];
      final remove = VersionPolicy.planRetention(versions, nowMillis: t0);
      expect(remove, hasLength(30));
      // Oldest first, and they are the oldest 30.
      expect(remove.first, 'v129');
      expect(remove.last, 'v100');
    });

    test(
      'conflict losers are never removed and do not count toward the cap',
      () {
        final versions = [
          for (var i = 0; i < 100; i++) v('v$i', 0, extra: i * 1000),
          for (var i = 0; i < 10; i++)
            v('c$i', 90 + i, reason: VersionReason.conflictLoser),
        ];
        expect(VersionPolicy.planRetention(versions, nowMillis: t0), isEmpty);
      },
    );

    test('is deterministic whatever the input order', () {
      final rng = Random(5);
      final versions = [
        for (var i = 0; i < 300; i++)
          VersionStub(
            id: 'v$i',
            savedAt: t0 - rng.nextInt(120 * 86400) * 1000,
            reason: VersionReason.autosave,
          ),
      ];
      final expected = VersionPolicy.planRetention(versions, nowMillis: t0);
      for (var s = 0; s < 5; s++) {
        final shuffled = [...versions]..shuffle(Random(s));
        expect(VersionPolicy.planRetention(shuffled, nowMillis: t0), expected);
      }
    });

    test('invariants over seeded random histories', () {
      for (var seed = 0; seed < 25; seed++) {
        final rng = Random(seed);
        final versions = [
          for (var i = 0; i < 250; i++)
            VersionStub(
              id: 'v$i',
              savedAt: t0 - rng.nextInt(200 * 86400) * 1000,
              reason: rng.nextInt(20) == 0
                  ? VersionReason.conflictLoser
                  : VersionReason.autosave,
            ),
        ];
        final remove = VersionPolicy.planRetention(
          versions,
          nowMillis: t0,
        ).toSet();
        final kept = versions.where((x) => !remove.contains(x.id)).toList();
        final nonLoser = kept
            .where((x) => x.reason != VersionReason.conflictLoser)
            .toList();
        expect(nonLoser.length, lessThanOrEqualTo(VersionPolicy.maxVersions));
        expect(
          versions
              .where((x) => x.reason == VersionReason.conflictLoser)
              .every((x) => !remove.contains(x.id)),
          isTrue,
        );
        // At most one old version per day survives.
        final oldDays = nonLoser
            .where((x) => x.savedAt < t0 - 30 * day)
            .map((x) => x.savedAt ~/ day)
            .toList();
        expect(oldDays.toSet().length, oldDays.length);
        // The newest non-loser is never removed.
        final newest =
            (versions
                    .where((x) => x.reason != VersionReason.conflictLoser)
                    .toList()
                  ..sort((a, b) => b.savedAt.compareTo(a.savedAt)))
                .first;
        expect(remove, isNot(contains(newest.id)));
      }
    });
  });

  test('reason db values round trip', () {
    for (final r in VersionReason.values) {
      expect(VersionReason.fromDb(r.dbValue), r);
    }
    expect(VersionReason.preRestore.dbValue, 'pre_restore');
    expect(() => VersionReason.fromDb('nope'), throwsArgumentError);
  });
}
