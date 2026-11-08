/// P6 audit: receipts and the file store under races and hostile input.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

Uint8List bytesOf(String s) => Uint8List.fromList(s.codeUnits);
Money rs(int minor) => Money(minor, Currency.pkr);

/// A store that can run something right after the bytes of a put are down, to
/// interleave a garbage collection between "bytes stored" and "row written".
final class HookedStore extends FileStore {
  HookedStore({int Function()? clock}) : _inner = MemoryFileStore(clock: clock);
  final MemoryFileStore _inner;
  Future<void> Function()? afterPut;

  @override
  Future<StoredFile> put(Stream<List<int>> bytes) async {
    final r = await _inner.put(bytes);
    final hook = afterPut;
    if (hook != null) await hook();
    return r;
  }

  @override
  Future<Uint8List?> read(String key) => _inner.read(key);
  @override
  Future<bool> exists(String key) => _inner.exists(key);
  @override
  Future<int?> sizeOf(String key) => _inner.sizeOf(key);
  @override
  Future<int?> modifiedAtMillis(String key) => _inner.modifiedAtMillis(key);
  @override
  Future<bool> delete(String key) => _inner.delete(key);
  @override
  Future<List<String>> keys() => _inner.keys();
}

void main() {
  late TaskFlowDatabase db;
  late Fixture f;
  late HookedStore store;
  late TombstoneService tombstones;
  late FileRepository files;
  late ReceiptRepository receipts;
  late AccountRepository accounts;
  late TransactionRepository txs;
  const retention = Duration(days: 30);

  setUp(() async {
    db = openTestDatabase();
    f = Fixture(db);
    await f.installDevice();
    store = HookedStore(clock: f.clock.call);
    tombstones = TombstoneService(db, f.sync);
    files = FileRepository(db, f.sync, store, tombstones);
    receipts = ReceiptRepository(db, f.sync, files, tombstones);
    accounts = AccountRepository(db, f.sync, tombstones);
    txs = TransactionRepository(db, f.sync);
  });
  tearDown(() => db.close());

  Future<TransactionRow> spend() async {
    final a = await accounts.create(
        name: 'Cash', kind: 'cash', openingBalance: rs(100000));
    return txs.create(
        accountId: a.id,
        type: EntryType.expense,
        amount: rs(1500),
        date: LocalDate(2026, 3, 1));
  }

  group('garbage collection racing an attach', () {
    test(
        'a receipt re-attached while its tombstoned file is being collected '
        'still has its bytes', () async {
      final t = await spend();
      final first = await receipts.attach(t.id,
          bytes: bytesOf('receipt'), mimeType: 'image/png');
      await receipts.detach(t.id, first.fileId);
      f.clock.advance(const Duration(days: 31));
      await files.collectGarbage(retention: retention); // row tombstoned
      f.clock.advance(const Duration(days: 31)); // blob is now collectable

      // The person attaches the same photo again; a collection pass runs
      // between the bytes and the row.
      store.afterPut = () async {
        store.afterPut = null;
        await files.collectGarbage(retention: retention);
      };
      final link = await receipts.attach(t.id,
          bytes: bytesOf('receipt'), mimeType: 'image/png');

      expect(await files.status(link.fileId), FileStatus.ok,
          reason: 'the attach reported success but the blob was collected');
      expect(await files.read(link.fileId), bytesOf('receipt'));
    });

    test('an old orphan blob that is staged again is not collected under it',
        () async {
      final t = await spend();
      // Bytes left by a crash 40 days ago (no row).
      await files.stage(bytesOf('old orphan'));
      f.clock.advance(const Duration(days: 40));
      store.afterPut = () async {
        store.afterPut = null;
        await files.collectGarbage(retention: retention);
      };
      final link = await receipts.attach(t.id,
          bytes: bytesOf('old orphan'), mimeType: 'image/png');
      expect(await files.status(link.fileId), FileStatus.ok);
    });
  });

  group('the directory store', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('tf_audit_files_'));
    tearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    test('keys that try to leave the root name nothing', () async {
      final s = DirectoryFileStore(dir);
      final outside = File('${dir.parent.path}/tf_audit_outside.txt')
        ..writeAsStringSync('secret');
      addTearDown(() {
        if (outside.existsSync()) outside.deleteSync();
      });
      for (final key in [
        '../tf_audit_outside.txt',
        'ab/../../tf_audit_outside.txt',
        '..\\tf_audit_outside.txt',
        '/etc/passwd',
        'ab/${'a' * 64}\n',
        'AB/${'A' * 64}',
        'ab/${'a' * 63}/',
        '',
      ]) {
        expect(await s.read(key), isNull, reason: key);
        expect(await s.exists(key), isFalse, reason: key);
        expect(await s.delete(key), isFalse, reason: key);
        expect(await s.sizeOf(key), isNull, reason: key);
      }
      expect(outside.existsSync(), isTrue);
    });

    test('a file row cannot hold a storage key outside the hash scheme',
        () async {
      for (final key in ['../x', '/etc/passwd', 'ab/zz']) {
        await expectLater(
          db.withCaptureSuspended(() => db.customStatement(
              'INSERT INTO files (id, hlc, updated_at, last_device_id, sha256, '
              'size_bytes, mime_type, storage_key) VALUES '
              "('i', 'h', 1, 'd', '${'a' * 64}', 1, 'image/png', '$key')")),
          throwsA(anything),
          reason: key,
        );
      }
    });

    test('a refused oversized stream leaves no temp file behind', () async {
      final s = DirectoryFileStore(dir);
      Stream<List<int>> big() async* {
        for (var i = 0; i < 11; i++) {
          yield Uint8List(1024 * 1024);
        }
      }

      await expectLater(s.put(big()), throwsA(isA<FileTooLargeException>()));
      expect(await s.keys(), isEmpty);
      final tmp = Directory('${dir.path}/.tmp');
      expect(!tmp.existsSync() || tmp.listSync().isEmpty, isTrue);
    });

    test('concurrent puts of the same bytes leave one blob and no temp files',
        () async {
      final s = DirectoryFileStore(dir);
      final results = await Future.wait([
        for (var i = 0; i < 8; i++) s.putBytes(bytesOf('same bytes')),
      ]);
      expect({for (final r in results) r.key}, hasLength(1));
      expect(await s.keys(), hasLength(1));
      expect(await s.read(results.first.key), bytesOf('same bytes'));
      final tmp = Directory('${dir.path}/.tmp');
      expect(!tmp.existsSync() || tmp.listSync().isEmpty, isTrue);
    });
  });
}
