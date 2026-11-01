library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:test/test.dart';
import 'package:tf_import/tf_import.dart';

import 'support/fixtures.dart';

Uint8List bytesOf(Object? json) =>
    Uint8List.fromList(utf8.encode(jsonEncode(json)));

LegacyFormatKind kindOf(Uint8List bytes) {
  try {
    LegacySource.fromBytes(bytes);
  } on LegacyFormatException catch (e) {
    return e.kind;
  }
  fail('expected a LegacyFormatException');
}

void main() {
  group('decoding', () {
    test('plain pretty JSON', () async {
      final json = await fixtureJson('rich');
      final source = LegacySource.fromBytes(plainPretty(json));
      expect(source.version, 2);
      expect(source.wasGzip, isFalse);
      expect(source.exportedAt, '2026-10-31T10:00:00.000Z');
      expect(source.collection('tasks'), hasLength(9));
    });

    test('gzip of compact JSON, detected by magic bytes', () async {
      final json = await fixtureJson('rich');
      final gz = gzipCompact(json);
      expect(gz[0], 0x1f);
      expect(gz[1], 0x8b);
      final source = LegacySource.fromBytes(gz);
      expect(source.wasGzip, isTrue);
      expect(source.collection('tasks'), hasLength(9));
    });

    test('gzip content is detected even without any file name', () async {
      // The reader only ever sees bytes, so a mislabelled extension cannot
      // matter. This pins that: the same JSON, both flavours, same rows.
      final json = await fixtureJson('rich');
      final a = LegacySource.fromBytes(plainPretty(json));
      final b = LegacySource.fromBytes(gzipCompact(json));
      expect(b.collection('habits').length, a.collection('habits').length);
    });

    test('a UTF-8 byte order mark is stripped', () async {
      final json = await fixtureJson('minimal');
      final withBom =
          Uint8List.fromList([0xEF, 0xBB, 0xBF, ...plainPretty(json)]);
      expect(LegacySource.fromBytes(withBom).collection('tasks'), hasLength(1));
    });

    test('a BOM inside gzip is stripped too', () async {
      final json = await fixtureJson('minimal');
      final body = [0xEF, 0xBB, 0xBF, ...utf8.encode(jsonEncode(json))];
      final gz = Uint8List.fromList(gzip.encode(body));
      expect(LegacySource.fromBytes(gz).collection('tasks'), hasLength(1));
    });

    test('non-ASCII text survives', () async {
      final json = await fixtureJson('minimal');
      ((json['tasks']! as List<Object?>).single!
          as Map<String, Object?>)['name'] = 'Café اردو \u{1F680}';
      final source = LegacySource.fromBytes(gzipCompact(json));
      final task = source.collection('tasks').single! as Map<String, Object?>;
      expect(task['name'], 'Café اردو \u{1F680}');
    });

    test('missing optional collections read as empty', () async {
      final source =
          LegacySource.fromBytes(plainPretty(await fixtureJson('minimal')));
      expect(source.collection('habits'), isEmpty);
      expect(source.hasCollection('habits'), isFalse);
      expect(source.hasCollection('tasks'), isTrue);
    });

    test('a null optional collection is treated as absent', () async {
      final json = await fixtureJson('minimal')
        ..['habits'] = null;
      final source = LegacySource.fromBytes(bytesOf(json));
      expect(source.collection('habits'), isEmpty);
    });

    test('settings are exposed and unknown top-level keys listed', () async {
      final json = await fixtureJson('minimal')
        ..['zzFutureCollection'] = <Object?>[]
        ..['aaFuture'] = 1;
      final source = LegacySource.fromBytes(bytesOf(json));
      expect(source.settings, isNotNull);
      expect(source.unknownTopLevelKeys, ['aaFuture', 'zzFutureCollection']);
    });
  });

  group('sha256', () {
    test('is of the ORIGINAL bytes, stable across reads', () async {
      final json = await fixtureJson('rich');
      final gz = gzipCompact(json);
      final first = LegacySource.fromBytes(gz);
      final second = LegacySource.fromBytes(gz);
      expect(first.sha256, second.sha256);
      expect(first.sha256, crypto.sha256.convert(gz).toString());
      expect(first.byteLength, gz.length);
    });

    test('differs between the two flavours of the same data', () async {
      final json = await fixtureJson('rich');
      expect(
        LegacySource.fromBytes(plainPretty(json)).sha256,
        isNot(LegacySource.fromBytes(gzipCompact(json)).sha256),
      );
    });
  });

  group('rejections', () {
    test('empty file', () {
      expect(kindOf(Uint8List(0)), LegacyFormatKind.notJson);
    });

    test('text that is not JSON', () {
      expect(
        kindOf(Uint8List.fromList(utf8.encode('{"version": 2,'))),
        LegacyFormatKind.notJson,
      );
      expect(
        kindOf(Uint8List.fromList(utf8.encode('hello'))),
        LegacyFormatKind.notJson,
      );
    });

    test('invalid UTF-8', () {
      expect(
        kindOf(Uint8List.fromList([0x7b, 0xff, 0xfe, 0x7d])),
        LegacyFormatKind.notJson,
      );
    });

    test('gzip magic with a corrupt body', () {
      expect(
        kindOf(Uint8List.fromList([0x1f, 0x8b, 0x08, 0x00, 0x01, 0x02, 0x03])),
        LegacyFormatKind.notGzip,
      );
    });

    test('truncated gzip', () async {
      final gz = gzipCompact(await fixtureJson('rich'));
      expect(kindOf(gz.sublist(0, gz.length ~/ 2)), LegacyFormatKind.notGzip);
    });

    test('JSON whose root is not an object', () {
      expect(kindOf(bytesOf([1, 2])), LegacyFormatKind.notAnObject);
      expect(kindOf(bytesOf('text')), LegacyFormatKind.notAnObject);
    });

    test('missing or empty version', () async {
      for (final v in [null, 0, '', false]) {
        final json = await fixtureJson('minimal')
          ..['version'] = v;
        expect(kindOf(bytesOf(json)), LegacyFormatKind.missingVersion,
            reason: 'version = $v');
      }
      final json = await fixtureJson('minimal')
        ..remove('version');
      expect(kindOf(bytesOf(json)), LegacyFormatKind.missingVersion);
    });

    test('unsupported version, with the number in the message', () async {
      for (final v in [1, 3, '2', 2.5, true]) {
        final json = await fixtureJson('minimal')
          ..['version'] = v;
        expect(kindOf(bytesOf(json)), LegacyFormatKind.unsupportedVersion,
            reason: 'version = $v');
      }
      final json = await fixtureJson('minimal')
        ..['version'] = 7;
      try {
        LegacySource.fromBytes(bytesOf(json));
      } on LegacyFormatException catch (e) {
        expect(e.message, contains('7'));
      }
    });

    test('missing tasks', () async {
      final json = await fixtureJson('minimal')
        ..remove('tasks');
      expect(kindOf(bytesOf(json)), LegacyFormatKind.missingTasks);
      json['tasks'] = null;
      expect(kindOf(bytesOf(json)), LegacyFormatKind.missingTasks);
    });

    test('a collection that is not an array', () async {
      for (final key in ['tasks', 'habits', 'financeTransactions']) {
        final json = await fixtureJson('minimal')
          ..[key] = {'a': 1};
        expect(kindOf(bytesOf(json)), LegacyFormatKind.wrongCollectionType,
            reason: key);
      }
      final json = await fixtureJson('minimal')
        ..['areas'] = 'oops';
      expect(kindOf(bytesOf(json)), LegacyFormatKind.wrongCollectionType);
    });

    test('a gzip bomb is refused once it inflates past the cap', () {
      // 2 MiB of zeros compresses to a couple of KiB.
      final bomb = Uint8List.fromList(gzip.encode(Uint8List(2 * 1024 * 1024)));
      expect(bomb.length, lessThan(8 * 1024));
      try {
        LegacySource.fromBytes(bomb, maxInflatedBytes: 1024 * 1024);
        fail('should throw');
      } on LegacyFormatException catch (e) {
        expect(e.kind, LegacyFormatKind.tooLarge);
        expect(e.message, isNotEmpty);
      }
    });

    test('the default cap is 512 MiB', () {
      expect(defaultMaxInflatedBytes, 512 * 1024 * 1024);
    });

    test('output exactly at the cap is accepted', () async {
      final bytes = plainPretty(await fixtureJson('minimal'));
      final gz = Uint8List.fromList(gzip.encode(bytes));
      expect(
        LegacySource.fromBytes(gz, maxInflatedBytes: bytes.length).version,
        2,
      );
      expect(
        () => LegacySource.fromBytes(gz, maxInflatedBytes: bytes.length - 1),
        throwsA(isA<LegacyFormatException>()),
      );
    });

    test('concatenated gzip members are rejected', () async {
      final json = await fixtureJson('minimal');
      final a = gzip.encode(utf8.encode(jsonEncode(json)));
      final b = gzip.encode(utf8.encode(' '));
      expect(
          kindOf(Uint8List.fromList([...a, ...b])), LegacyFormatKind.notGzip);
      // Even when the second member is empty.
      expect(
        kindOf(Uint8List.fromList([...a, ...gzip.encode(<int>[])])),
        LegacyFormatKind.notGzip,
      );
    });

    test('trailing garbage after the gzip member is rejected', () async {
      final a = gzipCompact(await fixtureJson('minimal'));
      expect(
        kindOf(Uint8List.fromList([...a, 1, 2, 3, 4])),
        LegacyFormatKind.notGzip,
      );
    });

    test('every kind carries a human message', () async {
      final json = await fixtureJson('minimal')
        ..['version'] = 9;
      try {
        LegacySource.fromBytes(bytesOf(json));
        fail('should throw');
      } on LegacyFormatException catch (e) {
        expect(e.message, isNotEmpty);
        expect(e.toString(), contains('unsupportedVersion'));
      }
    });
  });
}
