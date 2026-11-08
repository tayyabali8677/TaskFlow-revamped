import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  group('FractionalIndex', () {
    test('the first key and keys at either end', () {
      final first = FractionalIndex.between(null, null);
      expect(FractionalIndex.isValid(first), isTrue);
      final after = FractionalIndex.after(first);
      final before = FractionalIndex.before(first);
      expect(before.compareTo(first), lessThan(0));
      expect(after.compareTo(first), greaterThan(0));
      for (final k in [after, before]) {
        expect(FractionalIndex.isValid(k), isTrue);
      }
    });

    test('a key always fits between two neighbours', () {
      final a = FractionalIndex.between(null, null);
      final b = FractionalIndex.after(a);
      final m = FractionalIndex.between(a, b);
      expect(m.compareTo(a), greaterThan(0));
      expect(m.compareTo(b), lessThan(0));
    });

    test('adjacent digits grow a longer key instead of colliding', () {
      final m = FractionalIndex.between('1', '2');
      expect(m.compareTo('1'), greaterThan(0));
      expect(m.compareTo('2'), lessThan(0));
      final n = FractionalIndex.between(null, '1');
      expect(n.compareTo('1'), lessThan(0));
      expect(FractionalIndex.isValid(n), isTrue);
    });

    test(
      '1,000 insertions at the same spot never collide and stay ordered',
      () {
        final keys = <String>[
          FractionalIndex.between(null, null),
          FractionalIndex.after(FractionalIndex.between(null, null)),
        ];
        // Always insert just after the first key (the worst case: the gap
        // between the first key and its successor keeps halving).
        for (var i = 0; i < 1000; i++) {
          final k = FractionalIndex.between(keys.first, keys[1]);
          expect(k.compareTo(keys.first), greaterThan(0));
          expect(k.compareTo(keys[1]), lessThan(0));
          keys.insert(1, k);
        }
        expect(keys.toSet().length, keys.length);
        final sorted = [...keys]..sort();
        expect(sorted, keys);
      },
    );

    test('1,000 appends and 1,000 prepends stay ordered and unique', () {
      var last = FractionalIndex.between(null, null);
      var first = last;
      final tail = <String>[];
      final head = <String>[];
      for (var i = 0; i < 1000; i++) {
        last = FractionalIndex.after(last);
        tail.add(last);
        first = FractionalIndex.before(first);
        head.add(first);
      }
      final all = [...head.reversed, ...tail];
      expect(all.toSet().length, all.length);
      expect([...all]..sort(), all);
    });

    test('rejects invalid keys and inverted bounds', () {
      expect(() => FractionalIndex.between('a0', null), throwsArgumentError);
      expect(() => FractionalIndex.between('', null), throwsArgumentError);
      expect(() => FractionalIndex.between('b', 'a'), throwsArgumentError);
      expect(() => FractionalIndex.between('a', 'a'), throwsArgumentError);
      expect(FractionalIndex.isValid('a-b'), isFalse);
    });
  });
}
