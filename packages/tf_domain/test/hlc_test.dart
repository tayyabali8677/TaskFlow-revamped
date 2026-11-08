import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  const deviceA = '8f2a11d4c0b37e91';
  const deviceB = 'a1b2c3d4e5f60718';

  group('encoding', () {
    test('is exactly 34 characters', () {
      const clock = Hlc(millis: 0, counter: 0, deviceId: deviceA);
      expect(clock.toString().length, Hlc.encodedLength);
      expect(clock.toString(), '000000000000-0000-$deviceA');
    });

    test('stays fixed width across the whole range', () {
      // Variable width would break ordering outright: "9" sorts after "10".
      const values = [0, 1, 255, 1 << 20, 1 << 40, 0xFFFFFFFFFFFF];
      for (final millis in values) {
        final clock = Hlc(millis: millis, counter: 0, deviceId: deviceA);
        expect(clock.toString().length, 34, reason: 'millis $millis');
      }
      for (final counter in [0, 1, 255, 0xFFFF]) {
        final clock = Hlc(millis: 0, counter: counter, deviceId: deviceA);
        expect(clock.toString().length, 34, reason: 'counter $counter');
      }
    });

    test('emits only lowercase hex and dashes', () {
      final clock = Hlc(
        millis: DateTime(2026, 9, 17).millisecondsSinceEpoch,
        counter: 0xABCD,
        deviceId: deviceA,
      );
      expect(
        clock.toString(),
        matches(RegExp(r'^[0-9a-f]{12}-[0-9a-f]{4}-[0-9a-f]{16}$')),
      );
    });

    test('round trips through parse', () {
      const clock = Hlc(millis: 1789000000000, counter: 42, deviceId: deviceA);
      expect(Hlc.parse(clock.toString()), clock);
      expect(Hlc.parse(clock.toString()).toString(), clock.toString());
    });
  });

  group('parsing', () {
    test('rejects uppercase hex rather than normalising it', () {
      // 'A' is 0x41 and 'a' is 0x61, so uppercase sorts before lowercase. One
      // uppercase writer would silently corrupt ordering for everyone. Better
      // to fail at the boundary, where it is cheap to catch.
      const upper = '0193C4E8A1F0-0000-8F2A11D4C0B37E91';
      expect(upper.length, 34, reason: 'right length, wrong case');
      expect(Hlc.tryParse(upper), isNull);
      expect(() => Hlc.parse(upper), throwsFormatException);
    });

    test('rejects malformed input', () {
      for (final bad in [
        '', // empty
        '0193c4e8a1f0-0000-8f2a11d4c0b37e9', // 33 chars
        '0193c4e8a1f0-0000-8f2a11d4c0b37e911', // 35 chars
        '0193c4e8a1f00000-8f2a11d4c0b37e91', // missing a separator
        '0193c4e8a1f0_0000_8f2a11d4c0b37e91', // wrong separator
        '0193c4e8a1g0-0000-8f2a11d4c0b37e91', // 'g' is not hex
        'zzzzzzzzzzzz-0000-8f2a11d4c0b37e91',
      ]) {
        expect(Hlc.tryParse(bad), isNull, reason: 'should reject "$bad"');
      }
    });

    test('rejects a device id that is not 16 lowercase hex characters', () {
      expect(() => Hlc.zero('tooshort'), throwsArgumentError);
      expect(() => Hlc.zero('8F2A11D4C0B37E91'), throwsArgumentError);
      expect(() => Hlc.zero('8f2a11d4c0b37e911'), throwsArgumentError);
      expect(Hlc.zero(deviceA).deviceId, deviceA);
    });
  });

  group('lexicographic order equals causal order', () {
    test('holds for a large random sample', () {
      // The property the whole design rests on. If it fails, every ORDER BY
      // hlc in the database silently returns the wrong answer.
      final random = Random(20260917);
      final clocks = List<Hlc>.generate(400, (_) {
        return Hlc(
          millis: random.nextInt(1 << 32),
          counter: random.nextInt(0x10000),
          deviceId: random.nextBool() ? deviceA : deviceB,
        );
      });

      for (final a in clocks) {
        for (final b in clocks) {
          expect(
            a.toString().compareTo(b.toString()).sign,
            a.compareTo(b).sign,
            reason: 'string order must match causal order for $a vs $b',
          );
        }
      }
    });

    test('sorting by string matches sorting by value', () {
      final random = Random(7);
      final clocks = List<Hlc>.generate(
        200,
        (_) => Hlc(
          millis: random.nextInt(1 << 30),
          counter: random.nextInt(256),
          deviceId: random.nextBool() ? deviceA : deviceB,
        ),
      );

      final byValue = ([...clocks]..sort()).map((c) => c.toString()).toList();
      final byString = [...clocks.map((c) => c.toString())]..sort();
      expect(byValue, byString);
    });
  });

  group('tick', () {
    test('advances with the wall clock', () {
      final start = Hlc.zero(deviceA);
      final next = start.tick(wallMillis: 1000);
      expect(next.millis, 1000);
      expect(next.counter, 0);
      expect(next > start, isTrue);
    });

    test('uses the counter within the same millisecond', () {
      var clock = const Hlc(millis: 1000, counter: 0, deviceId: deviceA);
      final first = clock.tick(wallMillis: 1000);
      expect(first.millis, 1000);
      expect(first.counter, 1);

      clock = first;
      final second = clock.tick(wallMillis: 1000);
      expect(second.counter, 2);
      expect(second > first, isTrue);
    });

    test('stays monotonic when the wall clock goes backwards', () {
      // A user changing the device clock, or NTP correcting a drift. The HLC
      // must never emit a value that sorts earlier than one already issued.
      var clock = const Hlc(millis: 5000, counter: 0, deviceId: deviceA);
      final before = clock;

      for (final wall in [4000, 3000, 1, 0, 4999]) {
        final next = clock.tick(wallMillis: wall);
        expect(
          next > clock,
          isTrue,
          reason: 'tick at wall $wall must still advance',
        );
        clock = next;
      }
      expect(clock > before, isTrue);
      expect(
        clock.millis,
        5000,
        reason: 'physical part held, counter advanced',
      );
    });

    test('is strictly increasing over a long run', () {
      var clock = Hlc.zero(deviceA);
      final random = Random(99);
      var wall = 1000;
      for (var i = 0; i < 2000; i++) {
        wall += random.nextInt(3) - 1; // jitters forwards and backwards
        final next = clock.tick(wallMillis: wall);
        expect(next > clock, isTrue, reason: 'step $i');
        clock = next;
      }
    });
  });

  group('counter overflow', () {
    test('borrows a millisecond instead of wrapping', () {
      // Unreachable in practice, but an undefined overflow is a silent
      // corruption. The clock stays monotonic and drifts a hair ahead of real
      // time, which an HLC is allowed to do.
      const saturated = Hlc(millis: 1000, counter: 0xFFFF, deviceId: deviceA);
      final next = saturated.tick(wallMillis: 1000);

      expect(next.millis, 1001);
      expect(next.counter, 0);
      expect(next > saturated, isTrue);
      expect(next.toString().length, 34);
    });
  });

  group('merge', () {
    test('preserves causality across devices', () {
      const a = Hlc(millis: 1000, counter: 5, deviceId: deviceA);
      const remote = Hlc(millis: 2000, counter: 3, deviceId: deviceB);

      final merged = a.merge(remote, wallMillis: 1500);
      expect(merged > a, isTrue);
      expect(
        merged > remote,
        isTrue,
        reason: 'must sort after the clock it absorbed',
      );
      expect(merged.deviceId, deviceA, reason: 'stays this device');
    });

    test('advances the counter when both sides share a millisecond', () {
      const a = Hlc(millis: 2000, counter: 4, deviceId: deviceA);
      const remote = Hlc(millis: 2000, counter: 9, deviceId: deviceB);

      final merged = a.merge(remote, wallMillis: 2000);
      expect(merged.millis, 2000);
      expect(merged.counter, 10, reason: 'one past the highest seen');
      expect(merged > a, isTrue);
      expect(merged > remote, isTrue);
    });

    test('takes a leading wall clock', () {
      const a = Hlc(millis: 1000, counter: 7, deviceId: deviceA);
      const remote = Hlc(millis: 1200, counter: 2, deviceId: deviceB);

      final merged = a.merge(remote, wallMillis: 5000);
      expect(merged.millis, 5000);
      expect(merged.counter, 0);
      expect(merged > remote, isTrue);
    });

    test('a round trip between two devices keeps advancing', () {
      var a = Hlc.zero(deviceA);
      var b = Hlc.zero(deviceB);
      var wall = 1000;

      for (var i = 0; i < 50; i++) {
        a = a.tick(wallMillis: wall);
        b = b.merge(a, wallMillis: wall);
        expect(b > a, isTrue, reason: 'b saw a at step $i');

        b = b.tick(wallMillis: wall);
        a = a.merge(b, wallMillis: wall);
        expect(a > b, isTrue, reason: 'a saw b at step $i');

        if (i.isEven) wall += 1;
      }
    });
  });

  group('tie-break', () {
    test('two devices at the same instant resolve identically', () {
      // Both devices must independently reach the same winner, otherwise they
      // converge on different values and the merge is not deterministic.
      const fromA = Hlc(millis: 1000, counter: 0, deviceId: deviceA);
      const fromB = Hlc(millis: 1000, counter: 0, deviceId: deviceB);

      expect(fromA.compareTo(fromB).sign, -fromB.compareTo(fromA).sign);
      expect(fromA < fromB, deviceA.compareTo(deviceB) < 0);

      final onDeviceA = [fromA, fromB]..sort();
      final onDeviceB = [fromB, fromA]..sort();
      expect(
        onDeviceA.map((c) => c.toString()).toList(),
        onDeviceB.map((c) => c.toString()).toList(),
      );
    });
  });

  group('HlcClock', () {
    test('issues strictly increasing clocks', () {
      var wall = 1000;
      final clock = HlcClock(deviceId: deviceA, wallClock: () => wall);

      var previous = clock.issue();
      for (var i = 0; i < 100; i++) {
        if (i.isEven) wall += 1;
        final next = clock.issue();
        expect(next > previous, isTrue, reason: 'issue $i');
        previous = next;
      }
      expect(clock.last, previous);
    });

    test('observing a remote clock moves it forward', () {
      const wall = 1000;
      final clock = HlcClock(deviceId: deviceA, wallClock: () => wall);
      final local = clock.issue();

      const remote = Hlc(millis: 9000, counter: 3, deviceId: deviceB);
      final merged = clock.observe(remote);

      expect(merged > local, isTrue);
      expect(merged > remote, isTrue);
      expect(clock.last, merged);
      expect(clock.issue() > merged, isTrue);
    });

    test('a backwards system clock cannot rewind it', () {
      var wall = 10000;
      final clock = HlcClock(deviceId: deviceA, wallClock: () => wall);
      final before = clock.issue();

      wall = 1; // the user sets the date back
      final after = clock.issue();

      expect(after > before, isTrue);
      expect(after.millis, before.millis);
    });
  });
}
