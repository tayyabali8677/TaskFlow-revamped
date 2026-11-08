import 'dart:async';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

/// A save function the test controls.
class FakeStore {
  final List<String> saved = [];
  final List<Completer<void>> pending = [];
  Object? failWith;
  bool manual = false;

  Future<void> save(String content) {
    if (manual) {
      final c = Completer<void>();
      pending.add(c);
      return c.future.then((_) {
        if (failWith != null) throw failWith!;
        saved.add(content);
      });
    }
    if (failWith != null) return Future.error(failWith!);
    saved.add(content);
    return Future.value();
  }
}

class Clock {
  DateTime now = DateTime.utc(2026, 3, 1, 12);
  DateTime call() => now;
  void advance(Duration d) => now = now.add(d);
}

void main() {
  late FakeStore store;
  late Clock clock;
  late NoteSaveMachine machine;
  late List<NoteSaveStatus> seen;

  setUp(() {
    store = FakeStore();
    clock = Clock();
    machine = NoteSaveMachine(save: store.save, clock: clock.call);
    seen = [];
    machine.addListener(seen.add);
  });

  group('happy path', () {
    test('starts idle and clean', () {
      expect(machine.status, NoteSaveStatus.idle);
      expect(machine.hasUnsavedChanges, isFalse);
      expect(machine.canClose, isTrue);
    });

    test('edit makes it dirty, flush saves and reports saved', () async {
      machine.edit('hello');
      expect(machine.status, NoteSaveStatus.dirty);
      expect(machine.hasUnsavedChanges, isTrue);
      expect(await machine.flush(), isTrue);
      expect(store.saved, ['hello']);
      expect(machine.status, NoteSaveStatus.saved);
      expect(machine.lastSavedContent, 'hello');
      expect(machine.lastSavedAt, clock.now);
      expect(seen, [
        NoteSaveStatus.dirty,
        NoteSaveStatus.saving,
        NoteSaveStatus.saved,
      ]);
    });

    test('flush with nothing to save does not call the store', () async {
      expect(await machine.flush(), isTrue);
      expect(store.saved, isEmpty);
    });

    test('typing back to the saved text is clean again', () async {
      machine.edit('a');
      await machine.flush();
      machine.edit('ab');
      expect(machine.status, NoteSaveStatus.dirty);
      machine.edit('a');
      expect(machine.status, NoteSaveStatus.saved);
      expect(machine.hasUnsavedChanges, isFalse);
    });

    test('typing back to the initial text of a never-saved note is idle', () {
      final m = NoteSaveMachine(
        save: store.save,
        clock: clock.call,
        initialContent: 'start',
      );
      m.edit('start!');
      m.edit('start');
      expect(m.status, NoteSaveStatus.idle);
    });
  });

  group('autosave debounce', () {
    test('due only after the debounce since the last edit', () async {
      machine.edit('a');
      expect(machine.isAutosaveDue(), isFalse);
      clock.advance(const Duration(seconds: 1));
      machine.edit('ab'); // resets the window
      clock.advance(const Duration(seconds: 1, milliseconds: 999));
      expect(machine.isAutosaveDue(), isFalse);
      clock.advance(const Duration(milliseconds: 1));
      expect(machine.isAutosaveDue(), isTrue);
      expect(await machine.autosaveIfDue(), isTrue);
      expect(store.saved, ['ab']);
    });

    test('autosaveIfDue does nothing before it is due', () async {
      machine.edit('a');
      await machine.autosaveIfDue();
      expect(store.saved, isEmpty);
    });

    test('nothing is due when clean or failed', () async {
      expect(machine.isAutosaveDue(), isFalse);
      store.failWith = StateError('disk');
      machine.edit('a');
      await machine.flush();
      clock.advance(const Duration(minutes: 5));
      expect(machine.isAutosaveDue(), isFalse);
    });
  });

  group('failure keeps the words', () {
    test('a failed save is visible, keeps content and is retryable', () async {
      store.failWith = StateError('disk full');
      machine.edit('precious words');
      expect(await machine.flush(), isFalse);

      expect(machine.status, NoteSaveStatus.failed);
      expect(machine.content, 'precious words');
      expect(machine.hasUnsavedChanges, isTrue);
      expect(machine.canClose, isFalse);
      final failure = machine.failure!;
      expect(failure.retryable, isTrue);
      expect(failure.attempts, 1);
      expect(failure.error, isA<StateError>());
    });

    test('retry after the store recovers saves the content', () async {
      store.failWith = StateError('offline');
      machine.edit('words');
      await machine.flush();
      store.failWith = null;
      expect(await machine.retry(), isTrue);
      expect(store.saved, ['words']);
      expect(machine.status, NoteSaveStatus.saved);
      expect(machine.failure, isNull);
    });

    test('attempts count consecutive failures and reset on success', () async {
      store.failWith = StateError('x');
      machine.edit('w');
      await machine.flush();
      await machine.retry();
      await machine.retry();
      expect(machine.failure!.attempts, 3);
      store.failWith = null;
      await machine.retry();
      machine.edit('w2');
      store.failWith = StateError('y');
      await machine.flush();
      expect(machine.failure!.attempts, 1);
    });

    test('editing while failed keeps the failure showing', () async {
      store.failWith = StateError('x');
      machine.edit('a');
      await machine.flush();
      machine.edit('ab');
      expect(machine.status, NoteSaveStatus.failed);
      store.failWith = null;
      await machine.retry();
      expect(store.saved, ['ab'], reason: 'retry saves the newest text');
    });

    test('undoing the edits while failed clears the failure', () async {
      machine.edit('a');
      await machine.flush();
      store.failWith = StateError('x');
      machine.edit('ab');
      await machine.flush();
      machine.edit('a');
      expect(machine.status, NoteSaveStatus.saved);
    });

    test('a rejected save is not retryable', () async {
      store.failWith = const NoteSaveRejected('note was deleted');
      machine.edit('words');
      await machine.flush();
      expect(machine.failure!.retryable, isFalse);
      store.failWith = null;
      expect(await machine.retry(), isFalse);
      expect(store.saved, isEmpty);
      expect(machine.content, 'words');
    });

    test('retry without a failure does nothing', () async {
      expect(await machine.retry(), isFalse);
      machine.edit('a');
      expect(await machine.retry(), isFalse);
      expect(store.saved, isEmpty);
    });

    test('close reports unsaved content instead of dropping it', () async {
      store.failWith = StateError('x');
      machine.edit('keep me');
      expect(await machine.close(), isFalse);
      expect(machine.content, 'keep me');
    });

    test('close flushes and is safe when the save works', () async {
      machine.edit('done');
      expect(await machine.close(), isTrue);
      expect(store.saved, ['done']);
    });
  });

  group('edits during a save', () {
    test('are saved by the same flush, in order', () async {
      store.manual = true;
      machine.edit('a');
      final flushed = machine.flush();
      expect(machine.status, NoteSaveStatus.saving);

      machine.edit('ab'); // typed while the first write is in flight
      expect(machine.status, NoteSaveStatus.saving);

      store.pending[0].complete();
      await Future<void>.delayed(Duration.zero);
      store.pending[1].complete();
      expect(await flushed, isTrue);
      expect(store.saved, ['a', 'ab']);
      expect(machine.status, NoteSaveStatus.saved);
      expect(machine.hasUnsavedChanges, isFalse);
    });

    test('concurrent flushes share one write', () async {
      store.manual = true;
      machine.edit('a');
      final one = machine.flush();
      final two = machine.flush();
      expect(store.pending, hasLength(1));
      store.pending[0].complete();
      expect(await one, isTrue);
      expect(await two, isTrue);
      expect(store.saved, ['a']);
    });

    test('a failure during a save leaves later typing intact', () async {
      store.manual = true;
      store.failWith = StateError('x');
      machine.edit('a');
      final flushed = machine.flush();
      machine.edit('abc');
      store.pending[0].complete();
      expect(await flushed, isFalse);
      expect(machine.content, 'abc');
      expect(machine.status, NoteSaveStatus.failed);
    });

    test(
      'a second caller does not auto-retry a failed in-flight write',
      () async {
        store.manual = true;
        store.failWith = StateError('x');
        machine.edit('a');
        final one = machine.flush();
        final two = machine.flush();
        store.pending[0].complete();
        expect(await one, isFalse);
        expect(await two, isFalse);
        expect(store.pending, hasLength(1));
      },
    );

    test('canClose is false while a save is in flight', () async {
      store.manual = true;
      machine.edit('a');
      final f = machine.flush();
      expect(machine.canClose, isFalse);
      store.pending[0].complete();
      await f;
      expect(machine.canClose, isTrue);
    });
  });

  test('listeners can be removed', () {
    machine.removeListener(seen.add);
    machine.edit('a');
    // tear-off equality: Dart tear-offs of the same method are equal.
    expect(seen, isEmpty);
  });

  test('a scripted sequence ends with every typed character saved', () async {
    // Fail, recover, interleave edits: whatever happens, the last typed text
    // is what the store ends up with once nothing fails.
    var text = '';
    for (var i = 0; i < 30; i++) {
      text += String.fromCharCode(97 + i % 26);
      machine.edit(text);
      store.failWith = i % 3 == 0 ? StateError('flaky') : null;
      await machine.flush();
      expect(machine.content, text, reason: 'content is never lost');
    }
    store.failWith = null;
    expect(await machine.flush(), isTrue);
    expect(store.saved.last, text);
    expect(machine.hasUnsavedChanges, isFalse);
  });
}
