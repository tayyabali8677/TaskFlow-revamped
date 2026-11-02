/// Seeded random row states for the Merger property tests.
///
/// Every value a generator produces is a pure function of the clock that
/// "wrote" it, the way real data is: one hlc identifies one write, so two rows
/// holding the same clock for a column hold the same value and the same prev.
/// That keeps the algebra tests about the merge, not about impossible inputs.
/// [GenMode.chaotic] drops that guarantee on purpose.
library;

import 'dart:math';

import 'package:tf_sync/tf_sync.dart';

import 'builders.dart';

enum GenMode {
  /// A clock determines the value (the only thing a real device can produce).
  consistent,

  /// Values are arbitrary, so two writes may claim one clock.
  chaotic,
}

const _devices = [devA, devB, devC];

final class Gen {
  Gen(this.seed, {this.mode = GenMode.consistent}) : _r = Random(seed);

  final int seed;
  final GenMode mode;
  final Random _r;

  int nextInt(int max) => _r.nextInt(max);
  bool chance(double p) => _r.nextDouble() < p;

  /// Small ranges on purpose, so equal times, equal counters and ties on the
  /// device discriminator actually happen.
  String clock() => hlc(
        1 + _r.nextInt(14),
        counter: _r.nextInt(3),
        dev: _devices[_r.nextInt(_devices.length)],
      );

  static int _millisOf(String h) => int.parse(h.substring(0, 12), radix: 16);
  static int _counterOf(String h) => int.parse(h.substring(13, 17), radix: 16);
  static String _devOf(String h) => h.substring(18);

  /// The previous clock a write at [h] "built on": none for odd times,
  /// otherwise the same device one millisecond earlier.
  static String? prevOf(String h) {
    final ms = _millisOf(h);
    if (ms.isOdd || ms < 2) return null;
    return hlc(ms - 1, counter: _counterOf(h), dev: _devOf(h));
  }

  Object? _valueFor(String column, String h) {
    if (mode == GenMode.chaotic) {
      return _r.nextInt(3) == 0 ? null : 'x${_r.nextInt(4)}';
    }
    return 'v:$column:$h';
  }

  String? _prevFor(String h) {
    if (mode == GenMode.chaotic) return chance(0.5) ? clock() : null;
    return prevOf(h);
  }

  FieldValue field(String column) {
    final h = clock();
    return FieldValue(_valueFor(column, h), h, prev: _prevFor(h));
  }

  FieldValue tombstone() {
    final h = clock();
    final live = mode == GenMode.chaotic
        ? chance(0.5)
        : (_millisOf(h) + _counterOf(h)) % 3 == 0;
    final value = live
        ? null
        : (mode == GenMode.chaotic ? _r.nextInt(3) : _millisOf(h) * 1000);
    return FieldValue(value, h, prev: _prevFor(h));
  }

  /// A row of [table] with a random subset of its columns.
  ///
  /// Row metadata is a function of the newest mutable clock, as a real writer
  /// produces it, unless the mode is chaotic.
  RowState rowFor(TableDescriptor table,
      {String id = 'r1', double present = 0.7}) {
    final fields = <String, FieldValue>{};
    for (final c in table.columns) {
      if (table.isImmutable(c)) {
        // The creation fact is always present: ledger rows are born whole.
        fields[c] = FieldValue(
          mode == GenMode.chaotic ? 'm${_r.nextInt(3)}' : 'fact:$c',
          hlc(1, dev: devA),
        );
      } else if (chance(present)) {
        fields[c] = field(c);
      }
    }
    final del = tombstone();
    var newest = del.hlc;
    for (final e in fields.entries) {
      if (table.isImmutable(e.key)) continue;
      if (e.value.hlc.compareTo(newest) > 0) newest = e.value.hlc;
    }
    final int updatedAt;
    final String dev;
    if (mode == GenMode.chaotic) {
      updatedAt = _r.nextInt(5);
      dev = _devices[_r.nextInt(_devices.length)];
    } else {
      updatedAt = _millisOf(newest) * 7 + _counterOf(newest);
      dev = _devOf(newest);
    }
    return RowState(
      table: table.name,
      id: id,
      fields: fields,
      deletedAt: del,
      updatedAt: updatedAt,
      lastDeviceId: dev,
    );
  }
}
