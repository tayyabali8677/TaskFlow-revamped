import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/routes/route_ids.dart';

void main() {
  const v7 = '018f3c1e-7a2b-7c3d-8e4f-0123456789ab';
  const v4 = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';

  test('accepts v7 and v4 uuids in either case', () {
    expect(isUuid(v7), isTrue);
    expect(isUuid(v4), isTrue);
    expect(isUuid(v7.toUpperCase()), isTrue);
  });

  test('rejects everything else without throwing', () {
    for (final bad in [
      null,
      '',
      ' ',
      'abc',
      v7.substring(1),
      '$v7 ',
      '$v7;DROP',
      'zzzzzzzz-zzzz-zzzz-zzzz-zzzzzzzzzzzz',
      '\u0000',
      'é' * 36,
      'a' * 100000,
    ]) {
      expect(isUuid(bad), isFalse, reason: '$bad');
      expect(validRouteId(bad), isNull, reason: '$bad');
    }
  });

  test('validRouteId trims and lower-cases', () {
    expect(validRouteId('  ${v7.toUpperCase()} '), v7);
    expect(validRouteId(null), isNull);
  });
}
