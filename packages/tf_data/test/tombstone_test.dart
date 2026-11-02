/// Tombstone tests, implementing the checks required by
/// `docs/specs/04-SYNC-READINESS.md` sections 5.2, 5.3.3, 5.3.4 and 5.3.5.
library;

import 'dart:io';

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

void main() {
  late TaskFlowDatabase db;
  late Fixture fixture;
  late TombstoneService tombstones;
  late TombstoneCollector collector;

  setUp(() async {
    db = openTestDatabase();
    fixture = Fixture(db);
    await fixture.installDevice();
    tombstones = TombstoneService(db, fixture.sync);
    collector = TombstoneCollector(db);
  });

  tearDown(() => db.close());

  group('soft delete', () {
    test('tombstones every declared descendant, at every depth', () async {
      // Subtree completeness. A partial subtree tombstone is worse than none:
      // it leaves a parent deleted on one device and children alive on another,
      // which is exactly the orphan state this design exists to prevent.
      final tree = await fixture.seedTree();

      final counts = await tombstones.softDelete('areas', tree.areaId);

      expect(await fixture.isLive('areas', tree.areaId), isFalse);
      expect(await fixture.isLive('projects', tree.projectId), isFalse);
      expect(await fixture.isLive('tasks', tree.taskId), isFalse);
      expect(await fixture.isLive('subtasks', tree.subtaskId), isFalse);
      expect(await fixture.isLive('task_tags', tree.taskTagId), isFalse);

      expect(counts.total, 5);
      expect(counts.byTable, {
        'subtasks': 1,
        'task_tags': 1,
        'tasks': 1,
        'projects': 1,
        'areas': 1,
      });
    });

    test('does not touch anything outside the subtree', () async {
      final tree = await fixture.seedTree();
      // The tag itself is not owned by the task. Deleting the task removes the
      // membership, never the tag.
      await tombstones.softDelete('tasks', tree.taskId);

      expect(await fixture.isLive('task_tags', tree.taskTagId), isFalse);
      expect(await fixture.isLive('tags', tree.tagId), isTrue);
      expect(await fixture.isLive('projects', tree.projectId), isTrue);
      expect(await fixture.isLive('areas', tree.areaId), isTrue);
    });

    test('retains the row rather than removing it', () async {
      // The entire point. A removed row leaves the other device no evidence,
      // so it comes back on the next merge.
      final tree = await fixture.seedTree();
      await tombstones.softDelete('areas', tree.areaId);

      expect(await fixture.exists('areas', tree.areaId), isTrue);
      expect(
        await fixture.read<int>('areas', tree.areaId, 'deleted_at'),
        isNotNull,
      );
    });

    test('the whole subtree shares one causal position', () async {
      // Section 5.3.5, causal coherence. If parent and children carried
      // different clock readings, a merge could order a remote edit of a child
      // between them and revive that child under a dead parent.
      final tree = await fixture.seedTree();
      await tombstones.softDelete('areas', tree.areaId);

      final clocks = <String?>{
        await fixture.read<String>('areas', tree.areaId, 'hlc'),
        await fixture.read<String>('projects', tree.projectId, 'hlc'),
        await fixture.read<String>('tasks', tree.taskId, 'hlc'),
        await fixture.read<String>('subtasks', tree.subtaskId, 'hlc'),
        await fixture.read<String>('task_tags', tree.taskTagId, 'hlc'),
      };

      expect(clocks, hasLength(1), reason: 'one delete is one causal event');
      expect(clocks.single, isNotNull);
    });

    test('advances the clock past the rows it deletes', () async {
      final tree = await fixture.seedTree();
      final before = await fixture.read<String>('tasks', tree.taskId, 'hlc');

      await tombstones.softDelete('areas', tree.areaId);
      final after = await fixture.read<String>('tasks', tree.taskId, 'hlc');

      // A delete that did not sort after the row's last edit would lose to it.
      expect(after!.compareTo(before!), greaterThan(0));
    });

    test('stamps the deleting device', () async {
      final tree = await fixture.seedTree();
      await tombstones.softDelete('areas', tree.areaId);

      expect(
        await fixture.read<String>(
            'subtasks', tree.subtaskId, 'last_device_id'),
        fixture.device.toString(),
      );
    });

    test('deleting an already-deleted row writes no second tombstone',
        () async {
      // A second tombstone would move the row's causal position forward for no
      // reason, and could then win against a legitimate concurrent edit.
      final tree = await fixture.seedTree();
      await tombstones.softDelete('tasks', tree.taskId);
      final first = await fixture.read<String>('tasks', tree.taskId, 'hlc');

      final counts = await tombstones.softDelete('tasks', tree.taskId);

      expect(counts.total, 0);
      expect(await fixture.read<String>('tasks', tree.taskId, 'hlc'), first);
    });

    test('refuses a local-only table', () async {
      expect(
        () => tombstones.softDelete('device', fixture.device.toString()),
        throwsArgumentError,
      );
    });

    test('refuses an unregistered table', () async {
      expect(() => tombstones.softDelete('nope', 'x'), throwsStateError);
    });
  });

  group('restrict by policy', () {
    test('an account with transactions cannot be deleted', () async {
      // The money really moved. Quietly erasing the record of it is never what
      // was meant, so the delete is refused and the user reassigns first.
      final accountId = await _seedAccount(fixture);
      await _seedTransaction(fixture, accountId);

      await expectLater(
        tombstones.softDelete('accounts', accountId),
        throwsA(isA<DeleteRestrictedException>()),
      );

      expect(await fixture.isLive('accounts', accountId), isTrue);
    });

    test('the refusal names what is blocking it', () async {
      final accountId = await _seedAccount(fixture);
      await _seedTransaction(fixture, accountId);

      try {
        await tombstones.softDelete('accounts', accountId);
        fail('should have been refused');
      } on DeleteRestrictedException catch (e) {
        expect(e.blockedBy, {'transactions': 1});
        expect(e.toString(), contains('transactions'));
      }
    });

    test('an account whose transactions are gone can be deleted', () async {
      final accountId = await _seedAccount(fixture);
      final txId = await _seedTransaction(fixture, accountId);

      // A ledger row is voided, never deleted (the database refuses it), so
      // "gone" is a tombstone that arrived from a peer: written with capture
      // suspended, the way the sync store applies one.
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE transactions SET deleted_at = 1 WHERE id = ?', [txId]));
      final counts = await tombstones.softDelete('accounts', accountId);

      expect(counts.byTable, {'accounts': 1});
      expect(await fixture.isLive('accounts', accountId), isFalse);
    });

    test('an empty account can be deleted', () async {
      final accountId = await _seedAccount(fixture);
      expect((await tombstones.softDelete('accounts', accountId)).total, 1);
    });
  });

  group('atomicity', () {
    test('an injected failure mid-subtree leaves zero rows tombstoned',
        () async {
      // Section 5.3.3: the transaction commits or nothing changes. A partial
      // subtree tombstone is the worst outcome available, so this is the test
      // that matters most in the file.
      final tree = await fixture.seedTree();

      // Abort any update of subtasks, which the walk reaches after it has
      // already marked task_tags.
      await db.customStatement(
        'CREATE TRIGGER fail_subtasks BEFORE UPDATE ON subtasks '
        "BEGIN SELECT RAISE(ABORT, 'injected failure'); END",
      );

      await expectLater(
        tombstones.softDelete('areas', tree.areaId),
        throwsA(anything),
      );

      await db.customStatement('DROP TRIGGER fail_subtasks');

      // Every row, at every level, must still be live.
      expect(await fixture.isLive('areas', tree.areaId), isTrue);
      expect(await fixture.isLive('projects', tree.projectId), isTrue);
      expect(await fixture.isLive('tasks', tree.taskId), isTrue);
      expect(await fixture.isLive('subtasks', tree.subtaskId), isTrue);
      expect(await fixture.isLive('task_tags', tree.taskTagId), isTrue);
    });
  });

  group('counting for the confirm dialog', () {
    test('counts match what a delete would actually tombstone', () async {
      // The destructive-confirm dialog states real counts, and they come from
      // this same walk. A dialog that says "40 tasks" while the delete touches
      // a different set is worse than one that says nothing.
      final tree = await fixture.seedTree();

      final predicted = await tombstones.subtreeCounts('areas', tree.areaId);
      final actual = await tombstones.softDelete('areas', tree.areaId);

      expect(predicted.byTable, actual.byTable);
    });

    test('counting changes nothing', () async {
      final tree = await fixture.seedTree();
      await tombstones.subtreeCounts('areas', tree.areaId);
      expect(await fixture.isLive('areas', tree.areaId), isTrue);
      expect(await fixture.isLive('subtasks', tree.subtaskId), isTrue);
    });

    test('already-deleted rows are not counted twice', () async {
      final tree = await fixture.seedTree();
      await tombstones.softDelete('subtasks', tree.subtaskId);

      final counts = await tombstones.subtreeCounts('areas', tree.areaId);
      expect(counts.byTable.containsKey('subtasks'), isFalse);
      expect(counts.total, 4);
    });
  });

  group('garbage collection', () {
    test('a row inside the retention window is never purged', () async {
      // Purging early is the failure that matters: a device away longer than
      // the window never hears about the delete, so the row resurrects.
      final tree = await fixture.seedTree();
      await tombstones.softDelete('areas', tree.areaId);

      final removed = await collector.purge(
        now: DateTime.fromMillisecondsSinceEpoch(fixture.clock.millis),
      );

      expect(removed, isEmpty);
      expect(await fixture.exists('areas', tree.areaId), isTrue);
    });

    test('a row past the window is purged', () async {
      final tree = await fixture.seedTree();
      await tombstones.softDelete('areas', tree.areaId);

      final removed = await collector.purge(
        now: DateTime.fromMillisecondsSinceEpoch(
          fixture.clock.millis + const Duration(days: 91).inMilliseconds,
        ),
      );

      expect(removed['areas'], 1);
      expect(await fixture.exists('areas', tree.areaId), isFalse);
      expect(await fixture.exists('subtasks', tree.subtaskId), isFalse);
    });

    test('purging never violates a foreign key', () async {
      // GC is the only place physical deletion happens, and it runs
      // children-first so no constraint is violated on the way.
      final tree = await fixture.seedTree();
      await tombstones.softDelete('areas', tree.areaId);

      await collector.purge(
        now: DateTime.fromMillisecondsSinceEpoch(
          fixture.clock.millis + const Duration(days: 91).inMilliseconds,
        ),
      );

      expect(await db.foreignKeyViolations(), isEmpty);
    });

    test('a live row is never purged, however old its siblings', () async {
      final tree = await fixture.seedTree();
      await tombstones.softDelete('subtasks', tree.subtaskId);

      await collector.purge(
        now: DateTime.fromMillisecondsSinceEpoch(
          fixture.clock.millis + const Duration(days: 91).inMilliseconds,
        ),
      );

      expect(await fixture.exists('subtasks', tree.subtaskId), isFalse);
      // The task above it was never deleted, so it stays.
      expect(await fixture.exists('tasks', tree.taskId), isTrue);
    });

    test('a tombstoned parent with a live child is not purged', () async {
      // Impossible through softDelete, which tombstones the subtree, but
      // reachable through a merge that delivers a child late. Purging the
      // parent would orphan it.
      final tree = await fixture.seedTree();
      await tombstones.softDelete('areas', tree.areaId);

      // Revive one task, simulating a stale edit arriving from another device.
      // (Applying a remote change: capture and the stamp guard stand down.)
      await db.withCaptureSuspended(
        () => db.customStatement(
          'UPDATE tasks SET deleted_at = NULL WHERE id = ?',
          [tree.taskId],
        ),
      );

      await collector.purge(
        now: DateTime.fromMillisecondsSinceEpoch(
          fixture.clock.millis + const Duration(days: 91).inMilliseconds,
        ),
      );

      expect(await fixture.exists('tasks', tree.taskId), isTrue);
      expect(await fixture.exists('projects', tree.projectId), isTrue,
          reason: 'its child is still alive');
      expect(await db.foreignKeyViolations(), isEmpty);
    });

    test('reports tombstone counts for the health screen', () async {
      final tree = await fixture.seedTree();
      await tombstones.softDelete('areas', tree.areaId);

      expect(await collector.tombstoneCounts(), {
        'areas': 1,
        'projects': 1,
        'tasks': 1,
        'subtasks': 1,
        'task_tags': 1,
      });
    });
  });

  group('no hard delete path', () {
    test(
        'DELETE against a synchronisable table appears only in the collector (and restore)',
        () async {
      // Section 5.3.5's first required test. A user-facing delete must never
      // issue a DELETE statement, so the only file in the package permitted to
      // contain one is the garbage collector.
      final offenders = <String>[];
      final lib = Directory('lib');

      await for (final entity in lib.list(recursive: true)) {
        // Directory.list() returns backslash-separated paths on Windows, so
        // every comparison below normalises to forward slashes first --
        // otherwise the tombstones.dart exclusion silently never matches on
        // Windows and the collector's own legitimate DELETE trips this test.
        final path = entity.path.replaceAll('\\', '/');
        if (entity is! File || !path.endsWith('.dart')) continue;
        if (path.endsWith('.g.dart')) continue;
        if (path.endsWith('repository/tombstones.dart')) continue;
        // Documented allowlist entry: replace-all restore discards the whole
        // database, so there is nothing to tombstone for. See the doc comment
        // on BackupService.restore.
        if (path.endsWith('backup/backup_service.dart')) continue;

        // A DELETE of a LOCAL-ONLY table (the sync bookkeeping, say) has no
        // tombstone to write, so it is allowed anywhere. Anything else, or a
        // dynamic table name, is an offender.
        final source = await entity.readAsString();
        for (final m in RegExp(
          r'DELETE\s+FROM\s+["`]?([\w$\{\}.]+)',
          caseSensitive: false,
        ).allMatches(source)) {
          final target = m.group(1)!;
          final spec = schemaTables.where((s) => s.name == target);
          if (spec.isEmpty || spec.single.replicates) {
            offenders.add('${entity.path}: DELETE FROM $target');
          }
        }
      }

      expect(
        offenders,
        isEmpty,
        reason: 'a hard delete outside garbage collection leaves the other '
            'device no tombstone, so the row resurrects on the next merge',
      );
    });
  });
}

Future<String> _seedAccount(Fixture fixture) => fixture.insert('accounts', {
      'name': 'Cash',
      'kind': 'cash',
      'currency': 'PKR',
      'opening_balance_minor': 0,
      'archived': 0,
      'position': 0,
    });

Future<String> _seedTransaction(Fixture fixture, String accountId) =>
    fixture.insert('transactions', {
      'account_id': accountId,
      'entry_type': 'expense',
      'amount_minor': 25000,
      'currency': Currency.pkr.code,
      'date': '2026-03-03',
    });
