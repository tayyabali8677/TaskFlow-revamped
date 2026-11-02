import 'dart:convert';
import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_sync/tf_sync.dart';

import 'support/builders.dart';

void main() {
  group('canonicalJson', () {
    test('sorts keys at every depth and emits no whitespace', () {
      final out = canonicalJson({
        'b': 1,
        'a': {
          'z': null,
          'y': [1, 'x', true]
        },
      });
      expect(out, '{"a":{"y":[1,"x",true],"z":null},"b":1}');
    });

    test('is independent of insertion order', () {
      final a = <String, Object?>{'x': 1, 'y': 2, 'z': 3};
      final b = <String, Object?>{'z': 3, 'x': 1, 'y': 2};
      expect(canonicalJson(a), canonicalJson(b));
    });

    test('keeps int and double distinct', () {
      expect(canonicalJson(1), '1');
      expect(canonicalJson(1.0), '1.0');
    });

    test('escapes control characters and keeps unicode', () {
      expect(canonicalJson('a\nb"c'), r'"a\nb\"c"');
      expect(canonicalJson('اردو'), '"اردو"');
    });

    test('rejects values JSON cannot carry', () {
      expect(() => canonicalJson(double.nan), throwsArgumentError);
      expect(() => canonicalJson(double.infinity), throwsArgumentError);
      expect(() => canonicalJson(DateTime(2020)), throwsArgumentError);
      expect(() => canonicalJson({1: 'x'}), throwsArgumentError);
      expect(() => canonicalJson(Object()), throwsArgumentError);
    });

    test('freezeJson deep-copies so later mutation cannot change a value', () {
      final source = <String, Object?>{
        'list': [1, 2],
      };
      final frozen = freezeJson(source)! as Map<String, Object?>;
      (source['list']! as List<Object?>).add(3);
      expect(frozen['list'], [1, 2]);
      expect(
        () => (frozen['list']! as List<Object?>).add(9),
        throwsUnsupportedError,
      );
    });
  });

  group('FieldValue', () {
    test('requires a canonical hlc', () {
      expect(() => FieldValue('x', 'nope'), throwsArgumentError);
      expect(
        () => FieldValue('x', hlc(1).toUpperCase()),
        throwsArgumentError,
      );
      expect(() => FieldValue('x', hlc(1), prev: 'bad'), throwsArgumentError);
    });

    test('round trips through json, with and without prev', () {
      for (final f in [
        FieldValue('hello', hlc(5)),
        FieldValue(null, hlc(5), prev: hlc(2)),
        FieldValue({
          'a': [1, 2.5, null]
        }, hlc(9, counter: 3, dev: devB)),
      ]) {
        final back = FieldValue.fromJson(f.toJson());
        expect(back, f);
        expect(back.hashCode, f.hashCode);
      }
    });

    test('a null value is not the same as a missing prev', () {
      expect(FieldValue(null, hlc(1)).toJson().containsKey('p'), isFalse);
      expect(FieldValue(null, hlc(1)).toJson()['v'], isNull);
    });

    test('equality is by canonical value, hlc and prev', () {
      expect(FieldValue(1, hlc(1)), isNot(FieldValue(1.0, hlc(1))));
      expect(FieldValue(1, hlc(1)), isNot(FieldValue(1, hlc(2))));
      expect(
        FieldValue(1, hlc(2), prev: hlc(1)),
        isNot(FieldValue(1, hlc(2))),
      );
    });

    test('fromJson rejects malformed input', () {
      expect(() => FieldValue.fromJson('x'), throwsFormatException);
      expect(() => FieldValue.fromJson({'v': 1}), throwsFormatException);
      expect(
        () => FieldValue.fromJson({'v': 1, 'h': 5}),
        throwsFormatException,
      );
      expect(
        () => FieldValue.fromJson({'v': 1, 'h': 'short'}),
        throwsFormatException,
      );
      expect(
        () => FieldValue.fromJson({'v': 1, 'h': hlc(1), 'p': 7}),
        throwsFormatException,
      );
    });
  });

  group('RowState', () {
    RowState sample() => RowState(
          table: 'tasks',
          id: 't1',
          fields: {
            'title': FieldValue('Buy milk', hlc(3)),
            'due': FieldValue('2026-11-05', hlc(7, dev: devB), prev: hlc(3)),
          },
          deletedAt: FieldValue(null, hlc(1)),
          updatedAt: 1700000000000,
          lastDeviceId: 'dev-b',
        );

    test('hlc is the maximum over all field clocks and deleted_at', () {
      expect(sample().hlc, hlc(7, dev: devB));
      final tomb = sample();
      final withTomb = RowState(
        table: tomb.table,
        id: tomb.id,
        fields: tomb.fields,
        deletedAt: FieldValue(99, hlc(20), prev: hlc(1)),
        updatedAt: tomb.updatedAt,
        lastDeviceId: tomb.lastDeviceId,
      );
      expect(withTomb.hlc, hlc(20));
      expect(withTomb.isDeleted, isTrue);
      expect(sample().isDeleted, isFalse);
    });

    test('json round trip is exact and canonical text is stable', () {
      final r = sample();
      final back = RowState.fromJson(r.toJson());
      expect(back, r);
      expect(back.toCanonicalJson(), r.toCanonicalJson());
    });

    test('field insertion order does not change the canonical text', () {
      final a = RowState(
        table: 't',
        id: 'i',
        fields: {'b': FieldValue(1, hlc(1)), 'a': FieldValue(2, hlc(1))},
        deletedAt: FieldValue(null, hlc(1)),
        updatedAt: 1,
        lastDeviceId: 'd',
      );
      final b = RowState(
        table: 't',
        id: 'i',
        fields: {'a': FieldValue(2, hlc(1)), 'b': FieldValue(1, hlc(1))},
        deletedAt: FieldValue(null, hlc(1)),
        updatedAt: 1,
        lastDeviceId: 'd',
      );
      expect(a, b);
      expect(a.toCanonicalJson(), b.toCanonicalJson());
    });

    test('fields cannot be mutated through the getter', () {
      expect(
        () => sample().fields['x'] = FieldValue(1, hlc(1)),
        throwsUnsupportedError,
      );
    });

    test('reserved column names are rejected', () {
      for (final name in [
        'id',
        'hlc',
        'deleted_at',
        'updated_at',
        'last_device_id',
      ]) {
        expect(
          () => RowState(
            table: 't',
            id: 'i',
            fields: {name: FieldValue(1, hlc(1))},
            deletedAt: FieldValue(null, hlc(1)),
            updatedAt: 1,
            lastDeviceId: 'd',
          ),
          throwsArgumentError,
          reason: name,
        );
      }
    });

    test('deleted_at must be an integer or null', () {
      expect(
        () => RowState(
          table: 't',
          id: 'i',
          fields: const {},
          deletedAt: FieldValue('yesterday', hlc(1)),
          updatedAt: 1,
          lastDeviceId: 'd',
        ),
        throwsArgumentError,
      );
    });

    test('rejects empty identity and negative updatedAt', () {
      FieldValue live() => FieldValue(null, hlc(1));
      expect(
        () => RowState(
          table: '',
          id: 'i',
          fields: const {},
          deletedAt: live(),
          updatedAt: 1,
          lastDeviceId: 'd',
        ),
        throwsArgumentError,
      );
      expect(
        () => RowState(
          table: 't',
          id: '',
          fields: const {},
          deletedAt: live(),
          updatedAt: 1,
          lastDeviceId: 'd',
        ),
        throwsArgumentError,
      );
      expect(
        () => RowState(
          table: 't',
          id: 'i',
          fields: const {},
          deletedAt: live(),
          updatedAt: -1,
          lastDeviceId: 'd',
        ),
        throwsArgumentError,
      );
    });

    test('fromJson rejects malformed input', () {
      final good = sample().toJson();
      expect(() => RowState.fromJson(3), throwsFormatException);
      for (final key in ['t', 'id', 'f', 'd', 'u', 'dev']) {
        final broken = Map<String, Object?>.of(good)..remove(key);
        expect(() => RowState.fromJson(broken), throwsFormatException,
            reason: key);
      }
      expect(
        () => RowState.fromJson({...good, 'u': 'x'}),
        throwsFormatException,
      );
      expect(
        () => RowState.fromJson({
          ...good,
          'f': {'id': good['d']}
        }),
        throwsFormatException,
      );
    });

    test('2000 random rows survive a canonical text round trip', () {
      final rnd = Random(20261102);
      for (var i = 0; i < 2000; i++) {
        final n = rnd.nextInt(5);
        final r = RowState(
          table: 'tasks',
          id: 'id-${rnd.nextInt(50)}',
          fields: {
            for (var c = 0; c < n; c++)
              'c$c': FieldValue(
                [
                  null,
                  rnd.nextInt(1000),
                  'v${rnd.nextInt(9)}',
                  rnd.nextBool()
                ][rnd.nextInt(4)],
                hlc(rnd.nextInt(1000), counter: rnd.nextInt(3)),
              ),
          },
          deletedAt: FieldValue(null, hlc(rnd.nextInt(1000))),
          updatedAt: rnd.nextInt(1 << 30),
          lastDeviceId: 'd${rnd.nextInt(3)}',
        );
        final text = r.toCanonicalJson();
        final back = RowState.fromJson(jsonDecode(text));
        expect(back, r, reason: 'case $i');
        expect(back.toCanonicalJson(), text, reason: 'case $i');
      }
    });
  });
}
