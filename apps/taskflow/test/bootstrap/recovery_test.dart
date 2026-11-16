/// The system states of start-up (P7-T43): ST-04 (the database is opening),
/// ST-05 (it cannot be opened: recovery, never an error boundary that offers
/// to delete it) and the storage-full variant. No raw exception is ever
/// shown, and the damaged file is set aside, never deleted.
library;

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:taskflow/src/bootstrap/bootstrap_gate.dart';
import 'package:taskflow/src/bootstrap/startup_loading_screen.dart';
import 'package:taskflow/src/core/errors/storage_errors.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/database_connection.dart';
import 'package:taskflow/src/di/health_providers.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../features/settings/data_backup/harness.dart' show MemoryBackupStorage;

/// A failure whose description is what SQLite says; the tests never show it.
final class _Failure implements Exception {
  _Failure(this.text);
  final String text;
  @override
  String toString() => text;
}

void main() {
  group('classifying a failure', () {
    test('damaged files', () {
      for (final text in [
        'SqliteException(11): while selecting, database disk image is malformed',
        'SqliteException(26): file is not a database, SQLITE_NOTADB',
        'malformed database schema (tasks)',
        'SQLITE_CORRUPT',
      ]) {
        expect(classifyStartupError(_Failure(text)), StartupProblem.corrupt,
            reason: text);
      }
    });

    test('no room left', () {
      for (final text in [
        'SqliteException(13): database or disk is full',
        'FileSystemException: No space left on device, errno = 28',
        'There is not enough space on the disk. errno = 112',
        'SQLITE_FULL',
      ]) {
        expect(classifyStartupError(_Failure(text)), StartupProblem.storageFull,
            reason: text);
        expect(isStorageFullError(_Failure(text)), isTrue);
      }
    });

    test('anything else is other', () {
      expect(classifyStartupError(_Failure('disk is on fire')),
          StartupProblem.other);
      expect(classifyStartupError(StateError('x')), StartupProblem.other);
      expect(isStorageFullError(_Failure('locked')), isFalse);
      expect(isCorruptDatabaseError(_Failure('locked')), isFalse);
    });

    test('full wins over corrupt when both are said', () {
      expect(
        classifyStartupError(_Failure('database or disk is full; malformed')),
        StartupProblem.storageFull,
      );
    });
  });

  group('setting a damaged file aside', () {
    late Directory dir;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('taskflow-recovery');
    });
    tearDown(() => dir.delete(recursive: true));

    DatabaseRecovery recovery() => DatabaseRecovery(
          () async => dir,
          clock: () => DateTime(2026, 11, 8, 9, 5, 7),
        );

    test('renames the file and its companions, deleting nothing', () async {
      File(p.join(dir.path, databaseFileName)).writeAsStringSync('damaged');
      File(p.join(dir.path, '$databaseFileName-wal')).writeAsStringSync('w');
      File(p.join(dir.path, '$databaseFileName-shm')).writeAsStringSync('s');

      final moved = await recovery().setAside();

      expect(moved, '$databaseFileName.damaged-20261108-090507');
      expect(File(p.join(dir.path, databaseFileName)).existsSync(), isFalse);
      final kept = {for (final f in dir.listSync()) p.basename(f.path)};
      expect(kept, {
        '$databaseFileName.damaged-20261108-090507',
        '$databaseFileName-wal.damaged-20261108-090507',
        '$databaseFileName-shm.damaged-20261108-090507',
      });
      expect(
        File(p.join(dir.path, '$databaseFileName.damaged-20261108-090507'))
            .readAsStringSync(),
        'damaged',
        reason: 'the content is kept as it was',
      );
    });

    test('with no file there is nothing to move', () async {
      expect(await recovery().setAside(), isNull);
      expect(dir.listSync(), isEmpty);
    });

    test(
        'a real damaged file: opening fails as damage, then a fresh database '
        'opens in its place and the old file is still there', () async {
      File(p.join(dir.path, databaseFileName))
          .writeAsBytesSync(List<int>.filled(4096, 7));

      Object? failure;
      final broken = TaskFlowDatabase(
        NativeDatabase(File(p.join(dir.path, databaseFileName))),
      );
      try {
        await broken.foreignKeysEnabled();
      } on Object catch (e) {
        failure = e;
      } finally {
        await broken.close();
      }
      expect(failure, isNotNull, reason: 'a garbage file cannot be opened');
      expect(classifyStartupError(failure!), StartupProblem.corrupt);

      await recovery().setAside();

      final fresh = TaskFlowDatabase(
        NativeDatabase(File(p.join(dir.path, databaseFileName))),
      );
      expect(await fresh.foreignKeysEnabled(), isTrue);
      expect(DatabaseHealth(fresh).schemaVersion, fresh.schemaVersion);
      await fresh.close();
      expect(
        dir.listSync().map((f) => p.basename(f.path)),
        contains('$databaseFileName.damaged-20261108-090507'),
      );
    });
  });

  group('ST-04: opening the database', () {
    testWidgets(
        'shows what is happening, with a progress bar and no raw '
        'text', (tester) async {
      await tester.pumpWidget(const StartupLoadingScreen());
      expect(find.text('Preparing your data'), findsOneWidget);
      expect(find.textContaining('This can take a minute'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.bySemanticsLabel('Opening the database'), findsOneWidget);
    });

    testWidgets(
        'is what the gate shows while the database opens, and the '
        'app once it has', (tester) async {
      final db = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWith((ref) async => db)],
          child: const BootstrapGate(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text('app', key: Key('app')),
            ),
          ),
        ),
      );
      expect(find.byType(StartupLoadingScreen), findsOneWidget);
      // The database opens, then the two start-up preference reads finish.
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(find.byKey(const Key('app')), findsOneWidget);
    });

    testWidgets('fits a phone at 2x text', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // The screen builds its own app, so the text size comes from the
      // platform, as it does for a person.
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(const StartupLoadingScreen());
      expect(tester.takeException(), isNull);
    });
  });

  group('ST-05: the recovery screen', () {
    Future<(ProviderContainer, _Calls)> pumpRecovery(
      WidgetTester tester, {
      required Object error,
      int backups = 2,
      bool moveFails = false,
      Size size = const Size(1000, 800),
      double textScale = 1,
      Brightness brightness = Brightness.light,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final calls = _Calls(moveFails: moveFails);
      final storage = MemoryBackupStorage();
      for (var i = 0; i < backups; i++) {
        storage.files['b$i.tfbackup'] = Uint8List(1);
      }
      var opens = 0;
      final container = ProviderContainer(
        retry: (n, e) => null,
        overrides: [
          databaseProvider.overrideWith((ref) async {
            opens++;
            calls.opens = opens;
            if (!calls.recovered) throw error;
            return TaskFlowDatabase(NativeDatabase.memory());
          }),
          databaseRecoveryProvider.overrideWithValue(calls),
          backupStorageProvider.overrideWithValue(storage),
        ],
      );
      addTearDown(container.dispose);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const BootstrapGate(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text('app', key: Key('app')),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      return (container, calls);
    }

    testWidgets(
        'a damaged file: says so, counts the backups, offers three '
        'ways forward, shows no raw text', (tester) async {
      await pumpRecovery(
        tester,
        error:
            _Failure('SqliteException(11): database disk image is malformed'),
      );
      expect(find.text('TaskFlow cannot read its database'), findsOneWidget);
      expect(find.textContaining('Nothing has been deleted'), findsOneWidget);
      expect(find.text('2 backups were found in the backup folder.'),
          findsOneWidget);
      expect(find.text('Restore from a backup'), findsOneWidget);
      expect(find.text('Start with an empty database'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.textContaining('SqliteException'), findsNothing);
      expect(find.textContaining('malformed'), findsNothing);
    });

    testWidgets('no backups found is said plainly', (tester) async {
      await pumpRecovery(
        tester,
        error: _Failure('file is not a database'),
        backups: 0,
      );
      expect(find.text('No backups were found in the backup folder.'),
          findsOneWidget);
    });

    testWidgets('start empty: asks first, sets the file aside, opens the app',
        (tester) async {
      final (container, calls) = await pumpRecovery(
        tester,
        error: _Failure('file is not a database'),
      );
      await tester.tap(find.text('Start with an empty database'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Start with an empty database?'), findsOneWidget);
      expect(
          find.textContaining('kept next to the new database'), findsOneWidget);

      // Cancelling changes nothing.
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(calls.setAsideCalls, 0);

      await tester.tap(find.text('Start with an empty database'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Start empty'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 500));

      expect(calls.setAsideCalls, 1);
      expect(find.byKey(const Key('app')), findsOneWidget);
      expect(container.read(startLocationProvider), isNull);
    });

    testWidgets(
        'restore: the same, and the app then opens on Data and '
        'backup', (tester) async {
      final (container, calls) = await pumpRecovery(
        tester,
        error: _Failure('file is not a database'),
      );
      await tester.tap(find.text('Restore from a backup'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Start empty'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 500));

      expect(calls.setAsideCalls, 1);
      expect(container.read(startLocationProvider), '/settings/data-backup');
      expect(find.byKey(const Key('app')), findsOneWidget);
    });

    testWidgets('a file that cannot be moved says so and keeps the choices',
        (tester) async {
      final (_, calls) = await pumpRecovery(
        tester,
        error: _Failure('file is not a database'),
        moveFails: true,
      );
      await tester.tap(find.text('Start with an empty database'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Start empty'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.textContaining('The damaged file could not be moved'),
        findsOneWidget,
      );
      expect(find.text('Restore from a backup'), findsOneWidget);
      expect(find.byKey(const Key('app')), findsNothing);
      expect(calls.setAsideCalls, 1);
    });

    testWidgets('Try again opens the database again', (tester) async {
      final (container, calls) = await pumpRecovery(
        tester,
        error: _Failure('file is not a database'),
      );
      expect(calls.opens, 1);
      await tester.tap(find.text('Try again'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(calls.opens, 2);
      expect(container.read(databaseProvider),
          isA<AsyncError<TaskFlowDatabase>>());
    });

    testWidgets(
        'out of space: its own message, only Try again, nothing to '
        'delete or reset', (tester) async {
      await pumpRecovery(
        tester,
        error: _Failure('SqliteException(13): database or disk is full'),
      );
      expect(find.text('This device is out of storage space'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Start with an empty database'), findsNothing);
      expect(find.text('Restore from a backup'), findsNothing);
      expect(find.textContaining('SqliteException'), findsNothing);
    });

    testWidgets('any other failure: the plain start-up message, no raw text',
        (tester) async {
      await pumpRecovery(tester, error: _Failure('disk is on fire'));
      expect(find.text('TaskFlow could not start'), findsOneWidget);
      expect(find.textContaining('disk is on fire'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Start with an empty database'), findsNothing);
    });

    for (final dark in [false, true]) {
      testWidgets(
          '360 wide, 2x text, ${dark ? 'dark' : 'light'}: every variant fits',
          (tester) async {
        for (final text in [
          'file is not a database',
          'database or disk is full',
          'disk is on fire',
        ]) {
          await pumpRecovery(
            tester,
            error: _Failure(text),
            size: const Size(360, 640),
            textScale: 2,
            brightness: dark ? Brightness.dark : Brightness.light,
          );
          final list = find.byKey(const ValueKey('recovery-screen'));
          for (var i = 0; i < 6; i++) {
            await tester.drag(list, const Offset(0, -300));
            await tester.pump();
          }
          expect(tester.takeException(), isNull, reason: text);
          await tester.pumpWidget(const SizedBox());
        }
      });
    }

    testWidgets('the screen works by keyboard: Tab to Restore, Enter asks',
        (tester) async {
      await pumpRecovery(tester, error: _Failure('file is not a database'));
      bool focusIn(Finder f) => f.evaluate().any((e) {
            var within = false;
            FocusManager.instance.primaryFocus?.context
                ?.visitAncestorElements((a) {
              if (identical(a, e)) {
                within = true;
                return false;
              }
              return true;
            });
            return within;
          });

      final restore = find.widgetWithText(TfButton, 'Restore from a backup');
      for (var i = 0; i < 10 && !focusIn(restore); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(focusIn(restore), isTrue, reason: 'reachable by Tab');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Start with an empty database?'), findsOneWidget);
    });
  });
}

/// A stand-in recovery service that records what was asked.
final class _Calls implements DatabaseRecovery {
  _Calls({this.moveFails = false});

  final bool moveFails;
  int setAsideCalls = 0;
  int opens = 0;
  bool recovered = false;

  @override
  Future<String?> setAside() async {
    setAsideCalls++;
    if (moveFails) throw const FileSystemException('locked');
    recovered = true;
    return 'taskflow.sqlite.damaged-test';
  }
}
