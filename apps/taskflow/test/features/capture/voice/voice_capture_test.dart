/// Voice capture in quick capture (P7-T34, ST-12) over a fake engine: all nine
/// states, the permission paths, partial results that stay editable, the rule
/// that nothing is saved without a confirm (and even then only text enters the
/// field), cancelling, the build with no engine, the keyboard, and phone size
/// on both platform kinds.
///
/// What a headless run cannot do is hear: recognition quality, latency, the
/// system permission prompt and interruptions by a real call are device
/// checks (docs/handoff/OWNER-CHECKLIST.md, section S2).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/voice_providers.dart';
import 'package:taskflow/src/features/capture/capture_launcher.dart';
import 'package:taskflow/src/platform/voice/fake_voice_engine.dart';
import 'package:taskflow/src/platform/voice/voice_engine.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/pump_app.dart';

Widget _page() => Consumer(
      builder: (context, ref, _) => Center(
        child: TextButton(
          onPressed: () => launchCapture(
            context,
            ref,
            asSheet: ref.read(platformKindProvider) == TfPlatformKind.android,
          ),
          child: const Text('open capture'),
        ),
      ),
    );

Future<AppHarness> open(
  WidgetTester t, {
  FakeVoiceEngine? engine,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
  List<Override> overrides = const [],
}) async {
  final h = await pumpApp(
    t,
    home: _page(),
    platform: platform,
    size: size,
    textScale: textScale,
    overrides: [
      if (engine != null) voiceEngineProvider.overrideWithValue(engine),
      ...overrides,
    ],
  );
  await t.tap(find.text('open capture'));
  await t.pumpAndSettle();
  await h.settle();
  await t.pumpAndSettle();
  return h;
}

Future<void> tapKey(WidgetTester t, String key) async {
  final target = find.byKey(ValueKey(key));
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

/// Opens the panel and waits for the engine to be asked.
Future<void> speak(AppHarness h, WidgetTester t) async {
  await tapKey(t, 'capture-voice');
  await h.settle();
  await t.pumpAndSettle();
}

Future<void> emit(
  FakeVoiceEngine e,
  AppHarness h,
  WidgetTester t,
  VoiceEvent event,
) async {
  e.emit(event);
  await h.settle();
  await t.pumpAndSettle();
}

bool inState(String name) =>
    find.byKey(ValueKey('voice-panel-$name')).evaluate().isNotEmpty;

Future<List<TaskRow>> inbox(AppHarness h) =>
    h.write(() => h.tasks.listForProject(null));

String titleText(WidgetTester t) => t
    .widget<EditableText>(find.descendant(
      of: find.byKey(const ValueKey('capture-title')),
      matching: find.byType(EditableText),
    ))
    .controller
    .text;

TfButton button(WidgetTester t, String key) =>
    t.widget<TfButton>(find.byKey(ValueKey(key)));

void main() {
  group('a build with no engine (the shipped one)', () {
    testWidgets('says so and offers typing; nothing is recorded or saved',
        (t) async {
      final h = await open(t);
      expect(find.byKey(const ValueKey('capture-voice')), findsOneWidget);
      await speak(h, t);
      expect(inState('unavailable'), isTrue);
      expect(find.text('Voice input is not available'), findsOneWidget);
      expect(
        find.text(
            'This build of TaskFlow has no speech recognition. Typing works as always.'),
        findsOneWidget,
      );
      // The mic button is disabled while the panel is open.
      expect(button(t, 'capture-voice').onPressed, isNull);
      await tapKey(t, 'voice-close');
      expect(find.byKey(const ValueKey('capture-voice-panel')), findsNothing);
      expect(button(t, 'capture-voice').onPressed, isNotNull);
      expect(await inbox(h), isEmpty);
    });

    testWidgets('the default engine really is the unavailable one', (t) async {
      final h = await open(t);
      expect(
          h.container.read(voiceEngineProvider), isA<UnavailableVoiceEngine>());
    });
  });

  group('the happy path', () {
    testWidgets(
        'listen, understand, transcribe, review, edit, use: text only, then Add',
        (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await speak(h, t);
      expect(inState('listening'), isTrue);
      expect(engine.calls, contains('listen en'));
      expect(find.text('Listening'), findsOneWidget);

      await emit(
          engine, h, t, const VoiceLevelEvent(0.6, Duration(seconds: 7)));
      expect(find.text('0:07 so far'), findsOneWidget);
      expect(
        t
            .widget<LinearProgressIndicator>(
                find.byKey(const ValueKey('voice-level')))
            .value,
        0.6,
      );

      await emit(engine, h, t, const VoicePartialEvent('call mum tomo'));
      expect(inState('understanding'), isTrue);
      expect(find.text('call mum tomo'), findsOneWidget);

      await tapKey(t, 'voice-stop');
      expect(inState('transcribing'), isTrue);
      expect(engine.calls, contains('stop'));
      await emit(engine, h, t, const VoiceProgressEvent(0.5));
      expect(
        t
            .widget<LinearProgressIndicator>(
                find.byKey(const ValueKey('voice-progress')))
            .value,
        0.5,
      );

      await emit(engine, h, t, const VoiceFinalEvent('call mum tomorrow'));
      expect(inState('review'), isTrue);
      expect(find.text('Check the text'), findsOneWidget);
      expect(find.text('call mum tomorrow'), findsOneWidget);
      // Nothing is saved or even typed yet.
      expect(titleText(t), '');
      expect(await inbox(h), isEmpty);

      await t.enterText(
          find.byKey(const ValueKey('voice-transcript')), 'Call mum tomorrow');
      await t.pump();
      expect(find.byKey(const ValueKey('voice-parsed')), findsOneWidget);

      await tapKey(t, 'voice-use');
      await h.settle();
      expect(find.byKey(const ValueKey('capture-voice-panel')), findsNothing);
      expect(titleText(t), 'Call mum tomorrow');
      // The text is in the field, with its chips, and still not saved.
      expect(await inbox(h), isEmpty);
      expect(find.byKey(const ValueKey('capture-parsed')), findsOneWidget);

      await tapKey(t, 'capture-add');
      await h.settle();
      expect((await inbox(h)).map((x) => x.title), ['Call mum']);
    });

    testWidgets('the transcript joins what was already typed', (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await t.enterText(
          find.byKey(const ValueKey('capture-title')), 'Buy milk');
      await t.pump();
      await speak(h, t);
      await emit(engine, h, t, const VoiceFinalEvent('and eggs'));
      await tapKey(t, 'voice-use');
      expect(titleText(t), 'Buy milk and eggs');
    });
  });

  group('never saves without a confirm', () {
    testWidgets('discard drops the transcript; nothing is typed or saved',
        (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await speak(h, t);
      await emit(engine, h, t, const VoiceFinalEvent('delete everything'));
      expect(inState('review'), isTrue);
      await tapKey(t, 'voice-discard');
      await h.settle();
      expect(find.byKey(const ValueKey('capture-voice-panel')), findsNothing);
      expect(titleText(t), '');
      expect(await inbox(h), isEmpty);
    });

    testWidgets('a blank transcript cannot be used and says why', (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await speak(h, t);
      await emit(engine, h, t, const VoiceFinalEvent('something'));
      await t.enterText(find.byKey(const ValueKey('voice-transcript')), '   ');
      await t.pump();
      final use = button(t, 'voice-use');
      expect(use.onPressed, isNull);
      expect(use.disabledReason, 'Type or say something first.');
      expect(titleText(t), '');
    });

    testWidgets('Enter in the transcript uses it (keyboard only)', (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await speak(h, t);
      await emit(engine, h, t, const VoiceFinalEvent('water the plants'));
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(titleText(t), 'water the plants');
      expect(await inbox(h), isEmpty);
    });

    testWidgets('speak again drops the old text and listens afresh', (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await speak(h, t);
      await emit(engine, h, t, const VoiceFinalEvent('first try'));
      await tapKey(t, 'voice-again');
      await h.settle();
      await t.pumpAndSettle();
      expect(inState('listening'), isTrue);
      expect(engine.calls.where((c) => c.startsWith('listen')).length, 2);
      expect(find.text('first try'), findsNothing);
    });
  });

  group('permission', () {
    testWidgets('never asked: the question is shown, granting starts listening',
        (t) async {
      final gate = Completer<VoicePermission>();
      final engine = FakeVoiceEngine(current: VoicePermission.notAsked)
        ..requestGate = gate;
      final h = await open(t, engine: engine);
      await speak(h, t);
      expect(inState('permissionRequest'), isTrue);
      expect(
          find.text('Waiting for the microphone permission'), findsOneWidget);
      expect(engine.calls, contains('request'));
      expect(engine.listening, isFalse);
      gate.complete(VoicePermission.granted);
      await h.settle();
      await t.pumpAndSettle();
      expect(inState('listening'), isTrue);
      expect(engine.listening, isTrue);
    });

    testWidgets('refused once: says so, Ask again asks again', (t) async {
      final engine = FakeVoiceEngine(current: VoicePermission.notAsked)
        ..onRequest = VoicePermission.denied;
      final h = await open(t, engine: engine);
      await speak(h, t);
      expect(inState('permissionDenied'), isTrue);
      expect(find.text('The microphone is off'), findsOneWidget);
      expect(
          find.text('TaskFlow cannot hear you without microphone permission.'),
          findsOneWidget);
      expect(find.byKey(const ValueKey('voice-settings')), findsNothing);

      engine.onRequest = VoicePermission.granted;
      await tapKey(t, 'voice-ask');
      await h.settle();
      await t.pumpAndSettle();
      expect(inState('listening'), isTrue);
      expect(engine.calls.where((c) => c == 'request').length, 2);
    });

    testWidgets('refused for good: only the system settings help', (t) async {
      final engine = FakeVoiceEngine(current: VoicePermission.deniedForever);
      final h = await open(t, engine: engine);
      await speak(h, t);
      expect(inState('permissionDenied'), isTrue);
      expect(find.textContaining('refused for good'), findsOneWidget);
      expect(find.byKey(const ValueKey('voice-ask')), findsNothing);
      expect(engine.calls, isNot(contains('request')));

      await tapKey(t, 'voice-settings');
      expect(engine.calls, contains('settings'));
      expect(find.byKey(const ValueKey('voice-settings-failed')), findsNothing);

      engine.canOpenSettings = false;
      await tapKey(t, 'voice-settings');
      expect(
          find.byKey(const ValueKey('voice-settings-failed')), findsOneWidget);
    });
  });

  group('no speech, interruptions and failures', () {
    testWidgets('no speech: says so and can try again', (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await speak(h, t);
      await emit(engine, h, t, const VoiceNoSpeechEvent());
      expect(inState('noSpeech'), isTrue);
      expect(find.text('Nothing heard'), findsOneWidget);
      await tapKey(t, 'voice-retry');
      await h.settle();
      await t.pumpAndSettle();
      expect(inState('listening'), isTrue);
    });

    testWidgets('a blank final text is no speech', (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await speak(h, t);
      await emit(engine, h, t, const VoiceFinalEvent('  '));
      expect(inState('noSpeech'), isTrue);
    });

    testWidgets('a call during listening keeps the words heard, editable',
        (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await speak(h, t);
      await emit(engine, h, t, const VoicePartialEvent('book the dentist'));
      await emit(engine, h, t, const VoiceInterruptedEvent());
      expect(inState('review'), isTrue);
      expect(find.text('book the dentist'), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('voice-transcript')),
          'book the dentist on friday');
      await t.pump();
      await tapKey(t, 'voice-use');
      expect(titleText(t), 'book the dentist on friday');
    });

    testWidgets('a call before anything was heard is no speech', (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await speak(h, t);
      await emit(engine, h, t, const VoiceInterruptedEvent());
      expect(inState('noSpeech'), isTrue);
    });

    testWidgets('an engine failure is the unavailable state with its reason',
        (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await speak(h, t);
      await emit(engine, h, t, const VoiceFailedEvent());
      expect(inState('unavailable'), isTrue);
      expect(
        find.text(
            'Speech recognition stopped working. Typing works as always.'),
        findsOneWidget,
      );
    });

    for (final (reason, text) in [
      (
        VoiceUnavailableReason.noRecognizer,
        'This device has nothing to recognise speech with. Typing works as always.'
      ),
      (
        VoiceUnavailableReason.noMicrophone,
        'This device has no microphone. Typing works as always.'
      ),
    ]) {
      testWidgets('unavailable: ${reason.name}', (t) async {
        final engine = FakeVoiceEngine(
          caps: VoiceCapabilities(reason: reason),
        );
        final h = await open(t, engine: engine);
        await speak(h, t);
        expect(find.text(text), findsOneWidget);
      });
    }
  });

  group('cancelling', () {
    testWidgets('Cancel while listening stops the engine and closes the panel',
        (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await speak(h, t);
      await emit(engine, h, t, const VoicePartialEvent('half a sentence'));
      await tapKey(t, 'voice-cancel');
      await h.settle();
      expect(engine.calls, containsAll(['cancel', 'unsubscribed']));
      expect(find.byKey(const ValueKey('capture-voice-panel')), findsNothing);
      expect(titleText(t), '');
      expect(await inbox(h), isEmpty);
    });

    testWidgets('closing capture while listening releases the microphone',
        (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await speak(h, t);
      expect(engine.listening, isTrue);
      await tapKey(t, 'capture-close');
      await h.settle();
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('capture-title')), findsNothing);
      expect(engine.calls, containsAll(['cancel', 'unsubscribed']));
    });

    testWidgets('events that arrive after cancel are ignored', (t) async {
      final engine = FakeVoiceEngine();
      final h = await open(t, engine: engine);
      await speak(h, t);
      await tapKey(t, 'voice-cancel');
      await h.settle();
      // The stream was cancelled; a late event goes nowhere and breaks nothing.
      engine.emit(const VoiceFinalEvent('too late'));
      await h.settle();
      await t.pumpAndSettle();
      expect(find.text('too late'), findsNothing);
      expect(t.takeException(), isNull);
    });
  });

  group('phone size and large text', () {
    for (final platform in TfPlatformKind.values) {
      testWidgets('360 px at 2x text on ${platform.name}: listening and review',
          (t) async {
        final engine = FakeVoiceEngine();
        final h = await open(
          t,
          engine: engine,
          platform: platform,
          size: const Size(360, 740),
          textScale: 2,
        );
        await speak(h, t);
        expect(t.takeException(), isNull);
        await emit(
            engine, h, t, const VoiceLevelEvent(0.9, Duration(seconds: 65)));
        await emit(
            engine,
            h,
            t,
            const VoicePartialEvent(
                'call the dentist tomorrow morning and ask about the long invoice'));
        expect(t.takeException(), isNull);
        await emit(
            engine,
            h,
            t,
            const VoiceFinalEvent(
                'call the dentist tomorrow morning and ask about the long invoice'));
        expect(inState('review'), isTrue);
        expect(t.takeException(), isNull);
        await t.ensureVisible(find.byKey(const ValueKey('voice-use')));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });

      testWidgets(
          'the unavailable panel fits at 360 px and 2x on ${platform.name}',
          (t) async {
        final h = await open(
          t,
          platform: platform,
          size: const Size(360, 640),
          textScale: 2,
        );
        await speak(h, t);
        expect(t.takeException(), isNull);
        expect(inState('unavailable'), isTrue);
      });
    }
  });
}
