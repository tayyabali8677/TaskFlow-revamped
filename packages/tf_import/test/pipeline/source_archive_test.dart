import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:test/test.dart';
import 'package:tf_import/tf_import.dart';

import '../support/fixtures.dart';

String sha(List<int> b) => crypto.sha256.convert(b).toString();

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('tf_archive_'));
  tearDown(() => dir.deleteSync(recursive: true));

  group('DirectorySourceArchive', () {
    test('stores the original bytes gzip-compressed under their sha256',
        () async {
      final bytes = await fixtureBytes('rich');
      final archive = DirectorySourceArchive(Directory('${dir.path}/imports'));
      final saved = await archive.save(bytes, sha(bytes));
      expect(saved.sha256, sha(bytes));
      expect(saved.originalBytes, bytes.length);
      expect(saved.storedBytes, lessThan(bytes.length));
      expect(saved.location, endsWith('${sha(bytes)}.taskflow.gz'));
      expect(File(saved.location!).existsSync(), isTrue);
      expect(await archive.contains(sha(bytes)), isTrue);
      expect(await archive.load(sha(bytes)), bytes);
    });

    test('a gzip export is stored as the gzip bytes it was', () async {
      final json = await fixtureJson('rich');
      final gz = gzipCompact(json);
      final archive = DirectorySourceArchive(dir);
      await archive.save(gz, sha(gz));
      expect(await archive.load(sha(gz)), gz);
    });

    test('saving twice leaves one copy and no temporary file', () async {
      final bytes = await fixtureBytes('minimal');
      final archive = DirectorySourceArchive(dir);
      await archive.save(bytes, sha(bytes));
      final again = await archive.save(bytes, sha(bytes));
      expect(again.originalBytes, bytes.length);
      expect(dir.listSync().map((e) => e.uri.pathSegments.last).toList(),
          ['${sha(bytes)}.taskflow.gz']);
    });

    test('refuses bytes that do not match the checksum', () async {
      final bytes = await fixtureBytes('minimal');
      final archive = DirectorySourceArchive(dir);
      await expectLater(
        archive.save(bytes, sha(Uint8List.fromList([...bytes, 1]))),
        throwsA(isA<SourceArchiveException>()),
      );
      expect(dir.listSync(), isEmpty);
    });

    test('rejects a name that is not a sha256 (no path tricks)', () async {
      final archive = DirectorySourceArchive(dir);
      expect(() => archive.load('../../etc/passwd'), throwsArgumentError);
      expect(() => archive.contains('abc'), throwsArgumentError);
    });

    test('a damaged archive is detected, and replaced on the next save',
        () async {
      final bytes = await fixtureBytes('minimal');
      final archive = DirectorySourceArchive(dir);
      final saved = await archive.save(bytes, sha(bytes));
      File(saved.location!).writeAsBytesSync([1, 2, 3, 4]);
      await expectLater(
        archive.load(sha(bytes)),
        throwsA(isA<SourceArchiveException>()),
      );
      await archive.save(bytes, sha(bytes));
      expect(await archive.load(sha(bytes)), bytes);
    });

    test('a missing archive loads as null', () async {
      expect(await DirectorySourceArchive(dir).load('0' * 64), isNull);
    });
  });

  group('InMemorySourceArchive', () {
    test('round-trips and verifies', () async {
      final bytes = await fixtureBytes('rich');
      final archive = InMemorySourceArchive();
      await archive.save(bytes, sha(bytes));
      expect(await archive.load(sha(bytes)), bytes);
      expect(await archive.load('1' * 64), isNull);
      await expectLater(
        archive.save(Uint8List.fromList([1]), sha(bytes)),
        throwsA(isA<SourceArchiveException>()),
      );
    });
  });
}
