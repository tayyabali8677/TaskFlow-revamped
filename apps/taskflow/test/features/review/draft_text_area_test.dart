/// The text area of the rituals and the review: typing is written a moment
/// after the last key, when the app goes to the background and when the field
/// goes away, so leaving never loses it; a stored value never overwrites
/// typing; a failed save keeps the text and offers a retry.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/review/draft_text_area.dart';

import '../../support/pump_app.dart';

/// A mount whose stored value and epoch the test can move.
class _Host extends StatefulWidget {
  const _Host({
    required this.save,
    this.stored,
    this.epoch = 0,
  });

  final DraftSave save;
  final String? stored;
  final int epoch;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        child: DraftTextArea(
          stored: widget.stored,
          epoch: widget.epoch,
          label: 'Note',
          hint: 'Write here',
          save: widget.save,
        ),
      );
}

Finder get _field => find.byType(EditableText);

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(_field, text);
  await tester.pump();
}

void main() {
  group('saving', () {
    testWidgets('writes the text once, a moment after the last key',
        (tester) async {
      final saved = <String>[];
      await pumpApp(
        tester,
        home: _Host(save: (t) async => saved.add(t)),
      );
      await _type(tester, 'a');
      await tester.pump(const Duration(milliseconds: 400));
      await _type(tester, 'ab');
      await tester.pump(const Duration(milliseconds: 400));
      expect(saved, isEmpty, reason: 'each key restarts the wait');
      expect(find.text('Saving shortly'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 250));
      expect(saved, ['ab']);
      expect(find.text('Saved'), findsOneWidget);
    });

    testWidgets('typing back to the stored text writes nothing',
        (tester) async {
      final saved = <String>[];
      await pumpApp(
        tester,
        home: _Host(stored: 'same', save: (t) async => saved.add(t)),
      );
      await _type(tester, 'sam');
      await _type(tester, 'same');
      await tester.pump(draftSaveDelay * 2);
      expect(saved, isEmpty);
      expect(find.text('Saving shortly'), findsNothing);
    });

    testWidgets('leaving with unsaved typing writes it', (tester) async {
      final saved = <String>[];
      await pumpApp(
        tester,
        home: _Host(save: (t) async => saved.add(t)),
      );
      await _type(tester, 'half a thought');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(saved, ['half a thought']);
    });

    testWidgets('leaving with nothing unsaved writes nothing', (tester) async {
      final saved = <String>[];
      await pumpApp(
        tester,
        home: _Host(stored: 'kept', save: (t) async => saved.add(t)),
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(saved, isEmpty);
    });

    testWidgets('going to the background writes at once', (tester) async {
      final saved = <String>[];
      await pumpApp(
        tester,
        home: _Host(save: (t) async => saved.add(t)),
      );
      await _type(tester, 'before the call');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(saved, ['before the call']);
    });

    testWidgets('a second write waits for the first to finish', (tester) async {
      final gate = Completer<void>();
      final started = <String>[];
      var running = 0;
      var peak = 0;
      await pumpApp(
        tester,
        home: _Host(save: (t) async {
          started.add(t);
          running++;
          if (running > peak) peak = running;
          if (started.length == 1) await gate.future;
          running--;
        }),
      );
      await _type(tester, 'one');
      await tester.pump(draftSaveDelay);
      expect(started, ['one']);
      await _type(tester, 'one two');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(started, ['one'], reason: 'the first write is still running');
      gate.complete();
      await tester.pump();
      await tester.pump();
      expect(started, ['one', 'one two']);
      expect(peak, 1);
    });
  });

  group('failure', () {
    testWidgets('keeps the text, says so, and a retry writes it',
        (tester) async {
      var fail = true;
      final saved = <String>[];
      await pumpApp(
        tester,
        home: _Host(save: (t) async {
          if (fail) throw StateError('disk full');
          saved.add(t);
        }),
      );
      await _type(tester, 'precious');
      await tester.pump(draftSaveDelay);
      expect(
          find.text('Not saved yet. Your text is still here.'), findsOneWidget);
      expect(find.text('precious'), findsOneWidget);
      expect(find.textContaining('disk full'), findsNothing);
      fail = false;
      await tester.tap(find.text('Try saving again'));
      await tester.pump();
      expect(saved, ['precious']);
      expect(find.text('Saved'), findsOneWidget);
    });

    testWidgets('a failure while leaving is reported, not thrown',
        (tester) async {
      Object? reported;
      await pumpApp(
        tester,
        home: Builder(
          builder: (context) => DraftTextArea(
            stored: null,
            label: 'Note',
            save: (_) async => throw StateError('gone'),
            onError: (e, _) => reported = e,
          ),
        ),
      );
      await _type(tester, 'x');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(reported, isA<StateError>());
      expect(tester.takeException(), isNull);
    });
  });

  group('stored value', () {
    testWidgets('follows the stored value while nothing is unsaved',
        (tester) async {
      final saved = <String>[];
      final stored = ValueNotifier<String?>('first');
      addTearDown(stored.dispose);
      await pumpApp(
        tester,
        home: ValueListenableBuilder<String?>(
          valueListenable: stored,
          builder: (_, value, __) =>
              _Host(stored: value, save: (t) async => saved.add(t)),
        ),
      );
      expect(find.text('first'), findsOneWidget);
      stored.value = 'second';
      await tester.pump();
      expect(find.text('second'), findsOneWidget);
      expect(saved, isEmpty);
    });

    testWidgets('never overwrites typing with a stored value', (tester) async {
      final saved = <String>[];
      final notifier = ValueNotifier<String?>('stored');
      addTearDown(notifier.dispose);
      await pumpApp(
        tester,
        home: ValueListenableBuilder<String?>(
          valueListenable: notifier,
          builder: (_, stored, __) => _Host(
            stored: stored,
            save: (t) async => saved.add(t),
          ),
        ),
      );
      await _type(tester, 'typed on this device');
      notifier.value = 'written on another device';
      await tester.pump();
      expect(find.text('typed on this device'), findsOneWidget);
      expect(find.text('written on another device'), findsNothing);
      await tester.pump(draftSaveDelay);
      expect(saved, ['typed on this device']);
    });

    testWidgets('an epoch change drops typing and reloads the stored text',
        (tester) async {
      final saved = <String>[];
      final epoch = ValueNotifier<int>(0);
      final stored = ValueNotifier<String?>('on file');
      addTearDown(epoch.dispose);
      addTearDown(stored.dispose);
      await pumpApp(
        tester,
        home: ListenableBuilder(
          listenable: Listenable.merge([epoch, stored]),
          builder: (_, __) => _Host(
            stored: stored.value,
            epoch: epoch.value,
            save: (t) async => saved.add(t),
          ),
        ),
      );
      await _type(tester, 'unwanted');
      stored.value = null;
      epoch.value = 1;
      await tester.pump();
      expect(find.text('unwanted'), findsNothing);
      await tester.pump(draftSaveDelay * 2);
      expect(saved, isEmpty, reason: 'the dropped typing is never written');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(saved, isEmpty);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      testWidgets('360 px wide at 2x text, ${platform.name}', (tester) async {
        await pumpApp(
          tester,
          platform: platform,
          size: const Size(360, 640),
          textScale: 2,
          home: _Host(stored: 'x' * 400, save: (_) async {}),
        );
        await _type(tester, 'y' * 200);
        await tester.pump(draftSaveDelay);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
