/// The file store, the file index and receipts (P6-T06), against real SQLite
/// and (for the directory store) the real file system.
///
/// Acceptance: the same bytes are one file and many links; a missing file or
/// damaged bytes are reported, not hidden; garbage collection removes
/// unreferenced blobs only after the retention; no absolute path is in any
/// column; the 10 MB cap is a typed error; a failed attach leaves no row.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

Uint8List bytesOf(String s) => Uint8List.fromList(s.codeUnits);

// SHA-256 of the ASCII string "abc".
const abcSha =
    'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';

final d1 = LocalDate(2026, 3, 1);
Money rs(int minor) => Money(minor, Currency.pkr);

void main() {
  group('FileStore contract', () {
    late Directory dir;
    late int now;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('tf_files_');
      now = 1700000000000;
    });
    tearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    final makers = <String, FileStore Function(Directory, int Function())>{
      'memory': (_, clock) => MemoryFileStore(clock: clock),
      'directory': (d, _) => DirectoryFileStore(d),
    };

    for (final entry in makers.entries) {
      group(entry.key, () {
        late FileStore store;
        setUp(() => store = entry.value(dir, () => now));

        test('put hashes, keys by hash and reads back', () async {
          final s = await store.putBytes(bytesOf('abc'));
          expect(s.sha256, abcSha);
          expect(s.sizeBytes, 3);
          expect(s.key, 'ba/$abcSha');
          expect(await store.read(s.key), bytesOf('abc'));
          expect(await store.exists(s.key), isTrue);
          expect(await store.sizeOf(s.key), 3);
          expect(await store.keys(), [s.key]);
        });

        test('the same bytes are one blob', () async {
          final a = await store.putBytes(bytesOf('abc'));
          final b = await store.put(Stream.fromIterable([
            [97],
            [98, 99]
          ]));
          expect(b.key, a.key);
          expect(await store.keys(), hasLength(1));
        });

        test('empty content is storable and hashes correctly', () async {
          final s = await store.putBytes(Uint8List(0));
          expect(s.sizeBytes, 0);
          expect(s.sha256,
              'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855');
          expect(await store.read(s.key), isEmpty);
        });

        test('a damaged blob of the same key is replaced by a put', () async {
          final s = await store.putBytes(bytesOf('abc'));
          if (store is MemoryFileStore) {
            (store as MemoryFileStore).corrupt(s.key, bytesOf('a'));
          } else {
            File('${dir.path}/ba/$abcSha').writeAsBytesSync([97]);
          }
          expect(await store.sizeOf(s.key), 1);
          await store.putBytes(bytesOf('abc'));
          expect(await store.read(s.key), bytesOf('abc'));
        });

        test('more than 10 MB is a typed error and leaves nothing', () async {
          final big = Uint8List(maxStoredFileBytes + 1);
          await expectLater(
              store.putBytes(big), throwsA(isA<FileTooLargeException>()));
          // The streaming path refuses at the limit too.
          Stream<List<int>> chunks() async* {
            for (var i = 0; i < 11; i++) {
              yield Uint8List(1024 * 1024);
            }
          }

          await expectLater(
              store.put(chunks()), throwsA(isA<FileTooLargeException>()));
          expect(await store.keys(), isEmpty);
          if (store is DirectoryFileStore) {
            final leftovers =
                dir.listSync(recursive: true).whereType<File>().toList();
            expect(leftovers, isEmpty, reason: 'no temp file survives');
          }
        });

        test('exactly 10 MB is accepted', () async {
          final s = await store.putBytes(Uint8List(maxStoredFileBytes));
          expect(s.sizeBytes, maxStoredFileBytes);
        });

        test('a key that is not a hash key names nothing', () async {
          for (final bad in ['../x', 'ab/../../etc', '/abs', 'ab/cd', '']) {
            expect(isValidStorageKey(bad), isFalse, reason: bad);
            expect(await store.read(bad), isNull);
            expect(await store.exists(bad), isFalse);
            expect(await store.delete(bad), isFalse);
          }
          // A prefix that does not match the hash is not a key either.
          expect(isValidStorageKey('00/$abcSha'), isFalse);
          expect(() => storageKeyFor('ABC'), throwsArgumentError);
        });

        test('delete removes the blob once', () async {
          final s = await store.putBytes(bytesOf('abc'));
          expect(await store.delete(s.key), isTrue);
          expect(await store.delete(s.key), isFalse);
          expect(await store.read(s.key), isNull);
        });
      });
    }
  });

  group('files and receipts', () {
    late Directory dir;
    late TaskFlowDatabase db;
    late Fixture f;
    late FileStore store;
    late TombstoneService tombstones;
    late FileRepository files;
    late ReceiptRepository receipts;
    late AccountRepository accounts;
    late TransactionRepository txs;
    late FinanceCategoryRepository categories;

    setUp(() async {
      dir = Directory.systemTemp.createTempSync('tf_receipts_');
      db = openTestDatabase();
      f = Fixture(db);
      await f.installDevice();
      store = DirectoryFileStore(dir);
      tombstones = TombstoneService(db, f.sync);
      files = FileRepository(db, f.sync, store, tombstones);
      receipts = ReceiptRepository(db, f.sync, files, tombstones);
      accounts = AccountRepository(db, f.sync, tombstones);
      txs = TransactionRepository(db, f.sync);
      categories = FinanceCategoryRepository(db, f.sync, tombstones);
    });
    tearDown(() async {
      await db.close();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    Future<TransactionRow> spend([String? description]) async {
      final accts = await accounts.list();
      final a = accts.isEmpty
          ? await accounts.create(
              name: 'Cash', kind: 'cash', openingBalance: rs(100000))
          : accts.first;
      return txs.create(
        accountId: a.id,
        type: EntryType.expense,
        amount: rs(1500),
        date: d1,
        description: description,
      );
    }

    Future<int> count(String sql) async =>
        (await db.customSelect(sql).getSingle()).data.values.first! as int;

    test('add writes the bytes and one row with a derived id', () async {
      final row = await files.add(bytesOf('abc'),
          mimeType: 'image/jpeg', width: 10, height: 20);
      expect(row.id, storedFileId(abcSha));
      expect(row.sha256, abcSha);
      expect(row.sizeBytes, 3);
      expect(row.mimeType, 'image/jpeg');
      expect(row.storageKey, 'ba/$abcSha');
      expect((row.width, row.height), (10, 20));
      expect(await store.exists(row.storageKey), isTrue);
    });

    test('the same bytes added twice are one file row and one blob', () async {
      final a = await files.add(bytesOf('abc'), mimeType: 'image/png');
      final b = await files.add(bytesOf('abc'), mimeType: 'image/png');
      expect(b.id, a.id);
      expect(await count('SELECT COUNT(*) FROM files'), 1);
      expect(await store.keys(), hasLength(1));
    });

    test('a blank or malformed type is refused before anything is stored',
        () async {
      await expectLater(
          files.add(bytesOf('abc'), mimeType: ''), throwsArgumentError);
      await expectLater(
          files.add(bytesOf('abc'), mimeType: 'jpeg'), throwsArgumentError);
      await expectLater(
          files.add(bytesOf('abc'), mimeType: 'image/png', width: 0),
          throwsArgumentError);
      expect(await store.keys(), isEmpty);
      expect(await count('SELECT COUNT(*) FROM files'), 0);
    });

    test('over 10 MB: typed error, no row, no blob', () async {
      await expectLater(
          files.add(Uint8List(maxStoredFileBytes + 1), mimeType: 'image/png'),
          throwsA(isA<FileTooLargeException>()));
      expect(await count('SELECT COUNT(*) FROM files'), 0);
      expect(await store.keys(), isEmpty);
    });

    test('dedupe: the same bytes on two transactions are 1 file, 2 links',
        () async {
      final t1 = await spend('one');
      final t2 = await spend('two');
      final l1 = await receipts.attach(t1.id,
          bytes: bytesOf('abc'), mimeType: 'image/jpeg');
      final l2 = await receipts.attach(t2.id,
          bytes: bytesOf('abc'), mimeType: 'image/jpeg');
      expect(l1.fileId, l2.fileId);
      expect(l1.id, transactionReceiptId(t1.id, l1.fileId));
      expect(await count('SELECT COUNT(*) FROM files'), 1);
      expect(await count('SELECT COUNT(*) FROM transaction_receipts'), 2);
      expect(await store.keys(), hasLength(1));
    });

    test('attaching the same bytes to the same transaction twice is one link',
        () async {
      final t = await spend();
      await receipts.attach(t.id, bytes: bytesOf('abc'), mimeType: 'image/png');
      await receipts.attach(t.id, bytes: bytesOf('abc'), mimeType: 'image/png');
      expect(await count('SELECT COUNT(*) FROM transaction_receipts'), 1);
    });

    test('detach tombstones the link, keeps the file, and attach revives it',
        () async {
      final t = await spend();
      final l = await receipts.attach(t.id,
          bytes: bytesOf('abc'), mimeType: 'image/png');
      await receipts.detach(t.id, l.fileId);
      expect(await receipts.receiptsOf(t.id), isEmpty);
      expect(await count('SELECT COUNT(*) FROM transaction_receipts'), 1);
      expect(
          await count('SELECT COUNT(*) FROM transaction_receipts '
              'WHERE deleted_at IS NOT NULL'),
          1);
      expect(await count('SELECT COUNT(*) FROM files WHERE deleted_at IS NULL'),
          1);
      // Detaching again, or something never attached, is a no-op.
      await receipts.detach(t.id, l.fileId);
      await receipts.detach(t.id, 'nothing');
      final again = await receipts.attach(t.id,
          bytes: bytesOf('abc'), mimeType: 'image/png');
      expect(again.id, l.id);
      expect(again.deletedAt, isNull);
      expect(await receipts.receiptsOf(t.id), hasLength(1));
      expect(await count('SELECT COUNT(*) FROM transaction_receipts'), 1);
    });

    test(
        'attach needs a current transaction: not a missing, voided or '
        'corrected one', () async {
      Matcher violates(LedgerRule r) =>
          throwsA(isA<LedgerRuleViolation>().having((e) => e.rule, 'rule', r));
      await expectLater(
          receipts.attach('ghost',
              bytes: bytesOf('abc'), mimeType: 'image/png'),
          violates(LedgerRule.notFound));
      final voided = await spend();
      await txs.voidRecord(voided.id);
      await expectLater(
          receipts.attach(voided.id,
              bytes: bytesOf('abc'), mimeType: 'image/png'),
          violates(LedgerRule.notCurrent));
      final old = await spend();
      await txs.correct(old.id, amount: rs(1600));
      await expectLater(
          receipts.attach(old.id, bytes: bytesOf('abc'), mimeType: 'image/png'),
          violates(LedgerRule.notCurrent));
      expect(await count('SELECT COUNT(*) FROM files'), 0);
      expect(await store.keys(), isEmpty,
          reason: 'a refused attach stores no blob');
    });

    test(
        'a receipt follows a correction and is listed once, on the current '
        'row', () async {
      final t = await spend('lunch');
      await receipts.attach(t.id, bytes: bytesOf('abc'), mimeType: 'image/png');
      final c = await txs.correct(t.id, amount: rs(1700));
      final list = await receipts.list();
      expect(list, hasLength(1));
      expect(list.single.transaction.id, c.id);
      expect(list.single.file.sha256, abcSha);
      expect(await receipts.receiptsOf(c.id), hasLength(1));
    });

    test('a link on a superseded row resolves to the current row', () async {
      // A fork shape: the link names the old row only (as after a sync where
      // the correction arrived without the copied link).
      final t = await spend('lunch');
      final file = await files.add(bytesOf('abc'), mimeType: 'image/png');
      final c = await txs.correct(t.id, amount: rs(1700));
      await db.withCaptureSuspended(
          () => db.customStatement("INSERT INTO transaction_receipts "
              "(id, hlc, updated_at, last_device_id, transaction_id, file_id) "
              "VALUES ('${transactionReceiptId(t.id, file.id)}', "
              "'${f.sync.stamp().hlcSql}', 1, '${f.device}', '${t.id}', "
              "'${file.id}')"));
      final list = await receipts.list();
      expect(list.single.transaction.id, c.id);
    });

    test(
        'list filters by date, category and text; voided are excluded unless '
        'asked', () async {
      final food = await categories.create(name: 'Food', kind: 'expense');
      final a = await accounts.create(
          name: 'Cash', kind: 'cash', openingBalance: rs(100000));
      Future<TransactionRow> tx(String desc, LocalDate d, String? cat) =>
          txs.create(
              accountId: a.id,
              type: EntryType.expense,
              amount: rs(100),
              date: d,
              description: desc,
              categoryId: cat);
      final t1 = await tx('Grocery run', LocalDate(2026, 1, 5), food.id);
      final t2 = await tx('Taxi', LocalDate(2026, 2, 5), null);
      final t3 = await tx('Dinner', LocalDate(2026, 3, 5), food.id);
      await receipts.attach(t1.id, bytes: bytesOf('1'), mimeType: 'image/png');
      await receipts.attach(t2.id, bytes: bytesOf('2'), mimeType: 'image/png');
      await receipts.attach(t3.id, bytes: bytesOf('3'), mimeType: 'image/png');
      expect(await receipts.list(), hasLength(3));
      expect(
          (await receipts.list(categoryId: food.id))
              .map((e) => e.transaction.id),
          unorderedEquals([t1.id, t3.id]));
      expect(
          (await receipts.list(
                  from: LocalDate(2026, 2, 1), to: LocalDate(2026, 2, 28)))
              .map((e) => e.transaction.id),
          [t2.id]);
      expect(
          (await receipts.list(text: 'grocery')).single.transaction.id, t1.id);
      await txs.voidRecord(t2.id);
      expect(await receipts.list(), hasLength(2));
      expect(await receipts.list(includeVoided: true), hasLength(3));
    });

    test('status: ok, missing, corrupt (size and hash), and repair', () async {
      final t = await spend();
      final l = await receipts.attach(t.id,
          bytes: bytesOf('abcdef'), mimeType: 'image/png');
      expect(await files.status(l.fileId), FileStatus.ok);
      expect(await files.status(l.fileId, verifyHash: true), FileStatus.ok);

      final row = (await files.find(l.fileId))!;
      final path = '${dir.path}/${row.storageKey}';

      // Same size, different bytes: only the hash check sees it.
      File(path).writeAsBytesSync(bytesOf('abcdeX'));
      expect(await files.status(l.fileId), FileStatus.ok);
      expect(
          await files.status(l.fileId, verifyHash: true), FileStatus.corrupt);
      await expectLater(
          files.read(l.fileId), throwsA(isA<CorruptFileException>()));

      // Truncated: the cheap check sees it.
      File(path).writeAsBytesSync(bytesOf('abc'));
      expect(await files.status(l.fileId), FileStatus.corrupt);

      // Wrong replacement bytes are refused; right ones repair.
      await expectLater(files.repair(l.fileId, bytesOf('other')),
          throwsA(isA<FileHashMismatch>()));
      expect(await files.status(l.fileId), FileStatus.corrupt);
      expect(await files.repair(l.fileId, bytesOf('abcdef')), FileStatus.ok);
      expect(await files.read(l.fileId), bytesOf('abcdef'));

      // Gone.
      File(path).deleteSync();
      expect(await files.status(l.fileId), FileStatus.missing);
      expect(await files.read(l.fileId), isNull);
      expect(await files.repair(l.fileId, bytesOf('abcdef')), FileStatus.ok);

      await expectLater(files.status('no-such-file'), throwsStateError);
    });

    test('removeRow is refused while a live link names the file', () async {
      final t = await spend();
      final l = await receipts.attach(t.id,
          bytes: bytesOf('abc'), mimeType: 'image/png');
      await expectLater(
          files.removeRow(l.fileId), throwsA(isA<DeleteRestrictedException>()));
      await receipts.detach(t.id, l.fileId);
      await files.removeRow(l.fileId);
      expect(await files.find(l.fileId), isNull);
      // Adding the same bytes again revives the row.
      final back = await files.add(bytesOf('abc'), mimeType: 'image/png');
      expect(back.id, l.fileId);
      expect(back.deletedAt, isNull);
      expect(await count('SELECT COUNT(*) FROM files'), 1);
    });

    test('totals count live files and their bytes', () async {
      final t = await spend();
      await receipts.attach(t.id, bytes: bytesOf('abc'), mimeType: 'image/png');
      await receipts.attach(t.id,
          bytes: bytesOf('abcdef'), mimeType: 'image/png');
      final totals = await files.totals();
      expect((totals.count, totals.bytes), (2, 9));
    });

    test('no absolute path is in any column of the file tables', () async {
      final t = await spend();
      await receipts.attach(t.id, bytes: bytesOf('abc'), mimeType: 'image/png');
      for (final table in ['files', 'transaction_receipts']) {
        for (final row in await db.customSelect('SELECT * FROM $table').get()) {
          for (final v in row.data.values) {
            if (v is! String) continue;
            expect(v.contains(dir.path), isFalse, reason: '$table holds $v');
            expect(v.startsWith('/') || RegExp(r'^[A-Za-z]:[\\/]').hasMatch(v),
                isFalse,
                reason: '$table holds a path: $v');
            expect(v.contains('\\'), isFalse);
          }
        }
      }
    });

    group('garbage collection', () {
      late MemoryFileStore mem;
      late FileRepository gcFiles;
      late ReceiptRepository gcReceipts;
      const retention = Duration(days: 30);

      setUp(() {
        mem = MemoryFileStore(clock: f.clock.call);
        gcFiles = FileRepository(db, f.sync, mem, tombstones);
        gcReceipts = ReceiptRepository(db, f.sync, gcFiles, tombstones);
      });

      test(
          'a blob with no row (a crash between write and row) goes only '
          'after the retention', () async {
        final s = await gcFiles.stage(bytesOf('orphan'));
        var r = await gcFiles.collectGarbage(retention: retention);
        expect(r.blobsDeleted, 0);
        f.clock.advance(const Duration(days: 29));
        r = await gcFiles.collectGarbage(retention: retention);
        expect(r.blobsDeleted, 0);
        expect(await mem.exists(s.key), isTrue);
        f.clock.advance(const Duration(days: 2));
        r = await gcFiles.collectGarbage(retention: retention);
        expect(r.blobsDeleted, 1);
        expect(await mem.exists(s.key), isFalse);
      });

      test('a file still linked is never collected, however old', () async {
        final t = await spend();
        final l = await gcReceipts.attach(t.id,
            bytes: bytesOf('abc'), mimeType: 'image/png');
        f.clock.advance(const Duration(days: 400));
        final r = await gcFiles.collectGarbage(retention: retention);
        expect((r.rowsTombstoned, r.blobsDeleted), (0, 0));
        expect(await gcFiles.status(l.fileId), FileStatus.ok);
      });

      test(
          'an unlinked file is tombstoned after the retention and its blob '
          'goes after a second retention', () async {
        final t = await spend();
        final l = await gcReceipts.attach(t.id,
            bytes: bytesOf('abc'), mimeType: 'image/png');
        await gcReceipts.detach(t.id, l.fileId);
        var r = await gcFiles.collectGarbage(retention: retention);
        expect((r.rowsTombstoned, r.blobsDeleted), (0, 0),
            reason: 'detached just now: undo must still work');
        f.clock.advance(const Duration(days: 31));
        r = await gcFiles.collectGarbage(retention: retention);
        expect((r.rowsTombstoned, r.blobsDeleted), (1, 0));
        expect(await gcFiles.find(l.fileId), isNull);
        expect(await mem.keys(), hasLength(1));
        f.clock.advance(const Duration(days: 31));
        r = await gcFiles.collectGarbage(retention: retention);
        expect((r.rowsTombstoned, r.blobsDeleted), (0, 1));
        expect(await mem.keys(), isEmpty);
      });

      test('re-attaching inside the retention keeps the file', () async {
        final t = await spend();
        final l = await gcReceipts.attach(t.id,
            bytes: bytesOf('abc'), mimeType: 'image/png');
        await gcReceipts.detach(t.id, l.fileId);
        f.clock.advance(const Duration(days: 20));
        await gcReceipts.attach(t.id,
            bytes: bytesOf('abc'), mimeType: 'image/png');
        f.clock.advance(const Duration(days: 20));
        final r = await gcFiles.collectGarbage(retention: retention);
        expect((r.rowsTombstoned, r.blobsDeleted), (0, 0));
      });
    });

    test(
        'a failed link write after the blob was stored leaves no rows and '
        'the blob for the collector', () async {
      final t = await spend();
      // A failure injected between the file row and the link write.
      var calls = 0;
      final failing =
          ReceiptRepository(db, f.sync, files, tombstones, beforeLink: () {
        calls++;
        throw StateError('injected');
      });
      await expectLater(
          failing.attach(t.id, bytes: bytesOf('abc'), mimeType: 'image/png'),
          throwsStateError);
      expect(calls, 1);
      expect(await count('SELECT COUNT(*) FROM files'), 0,
          reason: 'the file row and the link are one transaction');
      expect(await count('SELECT COUNT(*) FROM transaction_receipts'), 0);
      expect(await store.keys(), hasLength(1),
          reason: 'file first, row after: the orphan is the collector\'s');
    });
  });
}
