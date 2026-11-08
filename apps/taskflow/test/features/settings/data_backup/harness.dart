/// Shared setup for the Data and backup widget tests: an in-memory database,
/// an in-memory backup folder, a fake file dialog, a fake clock.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/settings/data_backup/data_backup_screen.dart';
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:tf_data/tf_data.dart' hide FileTooLargeException;
import 'package:tf_import/tf_import.dart';
import 'package:tf_ui/tf_ui.dart';

/// Records what was saved; answers picks from a queue.
final class FakeFileGateway implements FileGateway {
  final List<PickedFile?> picks = [];
  final List<({String name, Uint8List bytes})> saved = [];
  bool saveSucceeds = true;
  bool saveThrows = false;
  bool pickThrows = false;
  bool tooLargeNext = false;
  int pickCalls = 0;

  @override
  Future<PickedFile?> pickFile({
    required String dialogTitle,
    required int maxBytes,
  }) async {
    pickCalls++;
    if (tooLargeNext) {
      tooLargeNext = false;
      throw FileTooLargeException(maxBytes + 1);
    }
    if (pickThrows) throw StateError('picker failed');
    return picks.isEmpty ? null : picks.removeAt(0);
  }

  @override
  Future<bool> saveFile({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    if (saveThrows) throw StateError('disk full');
    if (!saveSucceeds) return false;
    saved.add((name: fileName, bytes: bytes));
    return true;
  }
}

/// A backup folder in memory, so widget tests need no real file I/O.
final class MemoryBackupStorage implements BackupStorage {
  final Map<String, Uint8List> files = {};
  bool failWrites = false;

  /// When set, writes wait for it: holds a backup (and so a restore's safety
  /// backup) open so a test can try to start something else meanwhile.
  Completer<void>? writeGate;

  @override
  Future<void> write(String name, Uint8List bytes) async {
    if (failWrites) throw StateError('disk full');
    if (writeGate != null) await writeGate!.future;
    files[name] = bytes;
  }

  @override
  Future<List<String>> list() async => files.keys.toList();

  @override
  Future<Uint8List> read(String name) async => files[name]!;

  @override
  Future<void> delete(String name) async => files.remove(name);
}

/// An in-memory source archive that counts saves.
final class CountingArchive implements SourceArchive {
  final InMemorySourceArchive _inner = InMemorySourceArchive();
  int saves = 0;

  @override
  Future<ArchivedSource> save(Uint8List originalBytes, String sha256) {
    saves++;
    return _inner.save(originalBytes, sha256);
  }

  @override
  Future<Uint8List?> load(String sha256) => _inner.load(sha256);

  @override
  Future<bool> contains(String sha256) => _inner.contains(sha256);
}

Uint8List utf8Bytes(String s) => Uint8List.fromList(utf8.encode(s));

/// An old-app export. [accounts] and [transactions] are optional finance rows.
Uint8List legacyExport({
  List<Map<String, Object?>> tasks = const [],
  List<Map<String, Object?>> accounts = const [],
  List<Map<String, Object?>> transactions = const [],
}) {
  final json = <String, Object?>{
    'version': 2,
    'exportedAt': '2026-10-31T10:00:00.000Z',
    'tasks': tasks,
    'recurringTasks': <Object?>[],
    'taskSchedule': <Object?>[],
    'subtasks': <Object?>[],
    'badges': <Object?>[],
    'financeAccounts': accounts,
    'financeTransactions': transactions,
    'financeTransfers': <Object?>[],
  };
  return utf8Bytes(jsonEncode(json));
}

String uid(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

Map<String, Object?> legacyTask(int n, String name) => {
      'id': uid(100 + n),
      'name': name,
      'description': '',
      'status': 'not_started',
      'priority': 'medium',
      'category': 'work',
      'assignee': 'me',
      'dueDate': '2026-11-10',
      'tags': <Object?>[],
      'timeLogged': 0,
      'timeEstimate': 0,
      'scheduledFor': null,
      'notes': '',
      'createdAt': '2026-10-02T08:00:00.000Z',
      'updatedAt': '2026-10-02T09:00:00.000Z',
      'taskNumber': n,
    };

Map<String, Object?> legacyAccount(int n, String name, num base, num stored) =>
    {
      'id': uid(500 + n),
      'name': name,
      'type': 'cash',
      'baseBalance': base,
      'balance': stored,
      'createdAt': '2026-01-01T00:00:00.000Z',
      'updatedAt': '2026-01-01T00:00:00.000Z',
    };

Map<String, Object?> legacyExpense(int n, int account, num amount) => {
      'id': uid(1000 + n),
      'accountId': uid(500 + account),
      'amount': amount,
      'type': 'expense',
      'date': '2026-02-01',
      'createdAt': '2026-02-01T00:00:00.000Z',
      'updatedAt': '2026-02-01T00:00:00.000Z',
    };

/// A file whose one account reconciles (MATCH): 100 less 10 is the stored 90.
Uint8List cleanExport() => legacyExport(
      tasks: [
        legacyTask(1, 'Imported task one'),
        legacyTask(2, 'Imported two')
      ],
      accounts: [legacyAccount(1, 'Everyday', 100, 90)],
      transactions: [legacyExpense(1, 1, 10)],
    );

/// A file whose account cannot reconcile: 10.005 has a fraction of a cent, so
/// that record is not imported and the balance differs (MISMATCH, blocking).
Uint8List mismatchExport() => legacyExport(
      tasks: [legacyTask(1, 'Imported task one')],
      accounts: [legacyAccount(3, 'Savings', 100, 100)],
      transactions: [legacyExpense(3, 3, 10.005)],
    );

class DataHarness {
  DataHarness(this.tester);

  final WidgetTester tester;
  final TaskFlowDatabase db = TaskFlowDatabase(NativeDatabase.memory());
  final FakeFileGateway gateway = FakeFileGateway();
  final MemoryBackupStorage storage = MemoryBackupStorage();
  final CountingArchive archive = CountingArchive();
  DateTime now = DateTime(2026, 11, 1, 9);
  late ProviderContainer container;

  TaskRepository get tasks => container.read(taskRepositoryProvider);

  /// Overrides must be passed here, not added afterwards.
  Future<void> start({
    Size size = const Size(1280, 800),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    List<Override> overrides = const [],
    Widget screen = const DataBackupScreen(),
    Widget Function(Widget child)? wrap,
    Future<void> Function()? seed,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) async => db),
        backupStorageProvider.overrideWithValue(storage),
        sourceArchiveProvider.overrideWithValue(archive),
        fileGatewayProvider.overrideWithValue(gateway),
        clockProvider.overrideWithValue(() => now),
        appVersionProvider.overrideWith((ref) async => 'test'),
        ...overrides,
      ],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await tester.runAsync(db.close);
    });
    await tester.runAsync(() => container.read(syncContextProvider.future));
    if (seed != null) await tester.runAsync(seed);

    final app = UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: brightness == Brightness.dark ? TfTheme.dark() : TfTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(body: screen),
      ),
    );
    await tester.pumpWidget(wrap == null ? app : wrap(app));
    await settle();
  }

  /// Lets async work (providers, sqlite, the pipeline) run, then rebuilds.
  Future<void> settle([int rounds = 6]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Settles until [finder] matches something (or fails after ~3 seconds).
  Future<void> settleUntil(Finder finder) async {
    for (var i = 0; i < 200; i++) {
      if (finder.evaluate().isNotEmpty) return;
      await settle(1);
    }
    expect(finder, findsWidgets, reason: 'never appeared');
  }

  /// Taps a widget on the page, scrolling it into view first.
  Future<void> tap(Finder finder) async {
    for (var i = 0; i < 40 && finder.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pump();
    }
    expect(finder, findsWidgets, reason: 'not found even after scrolling');
    await tester.ensureVisible(finder.first);
    await tester.pump();
    await tester.tap(finder.first);
    await settle(2);
  }

  Future<void> tapText(String text) => tap(find.text(text));

  /// Taps a button inside the open dialog.
  Future<void> tapInDialog(String label) async {
    final target = find.descendant(
        of: find.byType(AlertDialog), matching: find.text(label));
    await tester.ensureVisible(target.first);
    await tester.pump();
    await tester.tap(target.first);
    // Long enough for the dialog's exit transition to finish.
    await settle(6);
  }

  /// Ticks the acknowledgement box in the open dialog, scrolling to it.
  Future<void> tickInDialog(String label) async {
    final box = find.text(label);
    await tester.ensureVisible(box);
    await tester.pump();
    await tester.tap(box);
    await tester.pump();
  }

  Future<List<String>> taskTitles() async {
    final rows = await tester.runAsync(() => tasks.listForProject(null));
    return [for (final r in rows!) r.title]..sort();
  }

  Future<void> seedTask(String title) async {
    await tester.runAsync(() => tasks.create(title: title));
  }

  void advance(Duration by) => now = now.add(by);

  /// How many times the importer stored a copy of a file.
  Future<int> archiveCount() async => archive.saves;

  bool buttonEnabled(String label) {
    // The page is a lazy list: scroll the label into the built range first.
    final scrollable = find.byType(Scrollable);
    for (var i = 0;
        i < 40 &&
            find.text(label).evaluate().isEmpty &&
            scrollable.evaluate().isNotEmpty;
        i++) {
      tester.state<ScrollableState>(scrollable.first).position.jumpTo(
            tester.state<ScrollableState>(scrollable.first).position.pixels +
                300,
          );
      tester.binding.scheduleFrame();
      tester.binding.handleBeginFrame(null);
      tester.binding.handleDrawFrame();
    }
    final button = tester.widget<TfButton>(
      find.ancestor(of: find.text(label), matching: find.byType(TfButton)).last,
    );
    return button.onPressed != null;
  }

  List<String> get backupNames => storage.files.keys.toList()..sort();
}
