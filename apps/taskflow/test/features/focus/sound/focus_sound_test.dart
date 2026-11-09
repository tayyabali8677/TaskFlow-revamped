/// Focus sound (P7-T32, S-49) with a fake engine: choosing, playing, mixing,
/// volumes, the sleep timer, failures that never touch the timer, a build with
/// no audio, remembering across a restart, the saved default, module hiding,
/// the keyboard, and phone size on both platform kinds.
///
/// What a headless run cannot do is hear: real sound, ducking and playing on
/// in the background are device checks.
library;

import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/audio/fake_audio_engine.dart';
import 'package:taskflow/src/audio/focus_audio_engine.dart';
import 'package:taskflow/src/di/audio_providers.dart';
import 'package:taskflow/src/di/data_providers.dart'
    show preferenceStoreProvider;
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/focus/sound/focus_sound_controller.dart';
import 'package:taskflow/src/features/focus/sound/focus_sound_labels.dart';
import 'package:taskflow/src/features/focus/sound/focus_sound_screen.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/features/search/search_registry.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/pump_app.dart';

AppHarness? _current;

/// Every test ends by closing its harness: that cancels the sleep timer and
/// stops the engine, so nothing stays pending.
void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await _current?.dispose();
      _current = null;
      await t.pump(const Duration(seconds: 1));
    });

Future<AppHarness> open(
  WidgetTester t,
  FakeAudioEngine engine, {
  TaskFlowDatabase? db,
  Size size = const Size(1000, 1400),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  List<Override> overrides = const [],
}) async {
  final app = await pumpApp(
    t,
    db: db,
    home: const FocusSoundScreen(),
    size: size,
    platform: platform,
    textScale: textScale,
    overrides: [
      focusAudioEngineProvider.overrideWithValue(engine),
      ...overrides,
    ],
  );
  _current = app;
  await app.settle();
  return app;
}

FocusSoundController controllerOf(AppHarness a) =>
    a.container.read(focusSoundProvider.notifier);

FocusSoundState stateOf(AppHarness a) => a.container.read(focusSoundProvider);

Future<void> tapKey(WidgetTester t, String key) async {
  final target = find.byKey(ValueKey(key));
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

bool chipSelected(WidgetTester t, String name) =>
    t.widget<TfChip>(find.byKey(ValueKey('fsound-ambient-$name'))).selected;

String groupValue(WidgetTester t) => t
    .widget<TfRadioGroup<String>>(find.byType(TfRadioGroup<String>))
    .groupValue!;

/// Sets the sleep timer through the select's own callback (its popup options
/// are not what is under test here).
Future<void> setTimerMinutes(WidgetTester t, int minutes) async {
  t.widget<TfSelect<int>>(find.byType(TfSelect<int>)).onChanged!(minutes);
  await t.pumpAndSettle();
}

void main() {
  group('choosing', () {
    tw('nothing selected: Play says why it is off, the picker is complete',
        (t) async {
      final engine = FakeAudioEngine();
      await open(t, engine);
      expect(find.text('Nothing selected'), findsOneWidget);
      final play =
          t.widget<TfButton>(find.byKey(const ValueKey('fsound-toggle')));
      expect(play.onPressed, isNull);
      expect(play.disabledReason, 'Choose a sound first.');
      for (final name in [
        'Rain',
        'Café',
        'Forest',
        'Brown noise',
        'White noise',
        'Ocean',
      ]) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      expect(groupValue(t), 'off');
      expect(
          find.byKey(const ValueKey('fsound-volume-binaural')), findsNothing);
      expect(engine.calls, isEmpty);
    });

    tw('an ambient sound is picked, and again turns it off', (t) async {
      await open(t, FakeAudioEngine());
      await tapKey(t, 'fsound-ambient-rain');
      expect(chipSelected(t, 'rain'), isTrue);
      expect(find.byKey(const ValueKey('fsound-summary')), findsOneWidget);
      expect(
        t.widget<Text>(find.byKey(const ValueKey('fsound-summary'))).data,
        'Rain',
      );
      await tapKey(t, 'fsound-ambient-rain');
      expect(chipSelected(t, 'rain'), isFalse);
      expect(find.text('Nothing selected'), findsOneWidget);
    });

    tw('one ambient sound at a time: another replaces the first', (t) async {
      await open(t, FakeAudioEngine());
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-ambient-ocean');
      expect(chipSelected(t, 'rain'), isFalse);
      expect(chipSelected(t, 'ocean'), isTrue);
    });

    tw('a binaural preset is picked, with the headphones and no-medicine notes',
        (t) async {
      await open(t, FakeAudioEngine());
      expect(
          find.text(
              'Use stereo headphones. Binaural tones do not work through speakers.'),
          findsOneWidget);
      expect(
        find.textContaining('not a medical treatment'),
        findsOneWidget,
      );
      await tapKey(t, 'fsound-binaural-deepFocus');
      expect(groupValue(t), 'deepFocus');
      expect(
          find.byKey(const ValueKey('fsound-volume-binaural')), findsOneWidget);
      await tapKey(t, 'fsound-binaural-off');
      expect(groupValue(t), 'off');
      expect(
          find.byKey(const ValueKey('fsound-volume-binaural')), findsNothing);
    });

    tw('the five presets and their frequencies are all offered', (t) async {
      await open(t, FakeAudioEngine());
      for (final text in [
        'Deep Focus. Beta waves, 14 Hz. Active thinking.',
        'Flow State. Gamma waves, 40 Hz. Peak performance.',
        'Calm Focus. Alpha waves, 8 Hz. Relaxed focus.',
        'Deep Relax. Theta waves, 5 Hz. Meditation.',
        'Deep Sleep. Delta waves, 2 Hz. Sleep.',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    tw('the summary names a mix', (t) async {
      await open(t, FakeAudioEngine());
      await tapKey(t, 'fsound-ambient-forest');
      await tapKey(t, 'fsound-binaural-calmFocus');
      expect(
        t.widget<Text>(find.byKey(const ValueKey('fsound-summary'))).data,
        'Forest and Calm Focus',
      );
    });
  });

  group('playing', () {
    tw('Play starts the ambient loop at the volume, as a mono WAV', (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-toggle');
      expect(stateOf(app).playing, isTrue);
      final layer = engine.playing[AudioLayer.ambient]!;
      expect(layer.soundId, 'ambient_rain');
      expect(layer.volumePercent, 40);
      final wav = decodeWavPcm16(layer.wav);
      expect(wav.channels, hasLength(1));
      expect(wav.frames, greaterThan(22050));
      expect(engine.playing.containsKey(AudioLayer.binaural), isFalse);
      expect(find.text('Stop'), findsOneWidget);
    });

    tw('binaural tones play as stereo, 200 Hz left and the beat on the right',
        (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      await tapKey(t, 'fsound-binaural-deepFocus');
      await tapKey(t, 'fsound-toggle');
      final layer = engine.playing[AudioLayer.binaural]!;
      expect(layer.soundId, 'binaural_deepFocus');
      expect(layer.volumePercent, 25);
      final wav = decodeWavPcm16(layer.wav);
      expect(wav.channels, hasLength(2));
      // 200 Hz and 214 Hz: rising zero crossings in one second.
      int crossings(Int16List s) {
        var n = 0;
        for (var i = 0; i < s.length; i++) {
          if (s[(i - 1) % s.length] < 0 && s[i] >= 0) n++;
        }
        return n;
      }

      expect(crossings(wav.channels[0]), 200);
      expect(crossings(wav.channels[1]), 214);
      expect(stateOf(app).playing, isTrue);
    });

    tw('two sounds mix: both layers play, Stop stops both', (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      await tapKey(t, 'fsound-ambient-brown');
      await tapKey(t, 'fsound-binaural-flowState');
      await tapKey(t, 'fsound-toggle');
      expect(engine.playing.keys.toSet(),
          {AudioLayer.ambient, AudioLayer.binaural});
      await tapKey(t, 'fsound-toggle');
      expect(engine.playing, isEmpty);
      expect(stateOf(app).playing, isFalse);
      expect(find.text('Play'), findsWidgets);
    });

    tw('changing the sound while playing swaps it at once', (t) async {
      final engine = FakeAudioEngine();
      await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-toggle');
      await tapKey(t, 'fsound-ambient-forest');
      expect(engine.playing[AudioLayer.ambient]!.soundId, 'ambient_forest');
      await tapKey(t, 'fsound-binaural-deepRelax');
      expect(
          engine.playing[AudioLayer.binaural]!.soundId, 'binaural_deepRelax');
      await tapKey(t, 'fsound-binaural-off');
      expect(engine.playing.keys, [AudioLayer.ambient]);
    });

    tw('turning off the last sound while playing stops', (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-toggle');
      await tapKey(t, 'fsound-ambient-rain');
      expect(stateOf(app).playing, isFalse);
      expect(engine.playing, isEmpty);
    });

    tw('a sound keeps playing when the screen is left', (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-toggle');
      await t.pumpWidget(const SizedBox());
      expect(engine.playing, isNotEmpty);
      expect(stateOf(app).playing, isTrue);
    });

    tw('the engine is stopped when the app closes', (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-toggle');
      await app.dispose();
      await t.pump();
      expect(engine.calls.last, 'stopAll');
      expect(engine.playing, isEmpty);
    });
  });

  group('volume', () {
    tw('the slider changes the volume of the playing layer live, and stores it',
        (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-toggle');
      final slider =
          t.widget<Slider>(find.byKey(const ValueKey('fsound-volume-ambient')));
      slider.onChanged!(70);
      await t.pump();
      expect(engine.playing[AudioLayer.ambient]!.volumePercent, 70);
      expect(find.text('70 percent'), findsOneWidget);
      slider.onChangeEnd!(70);
      await app.settle();
      expect(stateOf(app).ambientVolume, 70);
    });

    tw('volume is clamped to 0..100 and works while stopped', (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      await app.write(() => controllerOf(app).setAmbientVolume(250));
      expect(stateOf(app).ambientVolume, 100);
      await app.write(() => controllerOf(app).setAmbientVolume(-5));
      expect(stateOf(app).ambientVolume, 0);
      expect(engine.calls.where((c) => c.startsWith('volume')), isEmpty,
          reason: 'nothing is playing, so the engine is not told');
    });

    tw('the binaural layer has its own volume', (t) async {
      final engine = FakeAudioEngine();
      await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-binaural-deepFocus');
      await tapKey(t, 'fsound-toggle');
      t
          .widget<Slider>(find.byKey(const ValueKey('fsound-volume-binaural')))
          .onChanged!(10);
      await t.pump();
      expect(engine.playing[AudioLayer.binaural]!.volumePercent, 10);
      expect(engine.playing[AudioLayer.ambient]!.volumePercent, 40);
    });

    tw('sliders are labelled for assistive technology', (t) async {
      await open(t, FakeAudioEngine());
      final handle = t.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('^Ambient volume')), findsWidgets);
      handle.dispose();
    });
  });

  group('sleep timer', () {
    tw('counts down, and stops the sound when it runs out', (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await setTimerMinutes(t, 15);
      await tapKey(t, 'fsound-toggle');
      expect(find.text('15:00 left on the sleep timer'), findsOneWidget);
      await t.pump(const Duration(seconds: 61));
      expect(find.text('13:59 left on the sleep timer'), findsOneWidget);
      await t.pump(const Duration(minutes: 14));
      expect(stateOf(app).playing, isFalse);
      expect(engine.playing, isEmpty);
      expect(find.text('The sleep timer stopped the sound.'), findsOneWidget);
      expect(find.textContaining('left on the sleep timer'), findsNothing);
    });

    tw('without a timer the sound plays on', (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-toggle');
      await t.pump(const Duration(hours: 3));
      expect(stateOf(app).playing, isTrue);
      expect(find.textContaining('left on the sleep timer'), findsNothing);
    });

    tw('changing the length while playing restarts the countdown', (t) async {
      final engine = FakeAudioEngine();
      await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await setTimerMinutes(t, 30);
      await tapKey(t, 'fsound-toggle');
      await t.pump(const Duration(minutes: 10));
      await setTimerMinutes(t, 15);
      expect(find.text('15:00 left on the sleep timer'), findsOneWidget);
      await setTimerMinutes(t, 0);
      expect(find.textContaining('left on the sleep timer'), findsNothing);
    });

    tw('a stop by hand cancels the timer; the notice is for the timer only',
        (t) async {
      final engine = FakeAudioEngine();
      await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await setTimerMinutes(t, 15);
      await tapKey(t, 'fsound-toggle');
      await tapKey(t, 'fsound-toggle');
      await t.pump(const Duration(minutes: 20));
      expect(find.text('The sleep timer stopped the sound.'), findsNothing);
    });

    tw('a length that is not offered is ignored', (t) async {
      final app = await open(t, FakeAudioEngine());
      await app.write(() => controllerOf(app).setTimer(7));
      expect(stateOf(app).timerMinutes, 0);
    });
  });

  group('failures never touch the timer', () {
    tw('a sound that cannot start shows a notice and stops cleanly', (t) async {
      final engine = FakeAudioEngine()..failNext.add(AudioLayer.ambient);
      final app = await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-toggle');
      expect(stateOf(app).playing, isFalse);
      expect(find.byKey(const ValueKey('fsound-problem')), findsOneWidget);
      expect(find.text('The sound could not be played'), findsOneWidget);
      expect(find.textContaining('Your focus timer is not affected'),
          findsOneWidget);
      expect(engine.playing, isEmpty);
      expect(engine.calls, contains('stopAll'));
      // Retry works and the notice clears.
      await tapKey(t, 'fsound-toggle');
      expect(stateOf(app).playing, isTrue);
      expect(find.byKey(const ValueKey('fsound-problem')), findsNothing);
    });

    tw('the notice can be dismissed', (t) async {
      final engine = FakeAudioEngine()..failAlways = true;
      await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-toggle');
      expect(find.byKey(const ValueKey('fsound-problem')), findsOneWidget);
      await tapKey(t, 'fsound-problem-dismiss');
      expect(find.byKey(const ValueKey('fsound-problem')), findsNothing);
    });

    tw('a failure while switching sound stops everything and says so',
        (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-binaural-deepFocus');
      await tapKey(t, 'fsound-toggle');
      engine.failNext.add(AudioLayer.ambient);
      await tapKey(t, 'fsound-ambient-forest');
      expect(stateOf(app).playing, isFalse);
      expect(engine.playing, isEmpty);
      expect(find.byKey(const ValueKey('fsound-problem')), findsOneWidget);
    });

    tw('a failed start does not leave a running sleep timer', (t) async {
      final engine = FakeAudioEngine()..failAlways = true;
      final app = await open(t, engine);
      await tapKey(t, 'fsound-ambient-rain');
      await setTimerMinutes(t, 15);
      await tapKey(t, 'fsound-toggle');
      expect(stateOf(app).remainingSeconds, isNull);
      await t.pump(const Duration(minutes: 20));
      expect(find.text('The sleep timer stopped the sound.'), findsNothing);
    });
  });

  group('no audio on this build', () {
    tw('says so plainly, disables Play, and still remembers the choice',
        (t) async {
      final engine = FakeAudioEngine(
        availability: const AudioUnavailable('test build'),
      );
      final app = await open(t, engine);
      expect(find.byKey(const ValueKey('fsound-unavailable')), findsOneWidget);
      expect(find.text('Sound is not available on this build'), findsOneWidget);
      await tapKey(t, 'fsound-ambient-rain');
      final play =
          t.widget<TfButton>(find.byKey(const ValueKey('fsound-toggle')));
      expect(play.onPressed, isNull);
      expect(play.disabledReason, 'Sound is not available on this build.');
      expect(chipSelected(t, 'rain'), isTrue);
      await app.write(() => controllerOf(app).play());
      expect(stateOf(app).playing, isFalse);
      expect(engine.calls, isEmpty, reason: 'the engine is never asked');
    });

    tw('the unavailable engine refuses to play and ignores the rest',
        (t) async {
      const engine = UnavailableAudioEngine('nope');
      expect(engine.availability, isA<AudioUnavailable>());
      await expectLater(
        engine.play(AudioLayer.ambient,
            soundId: 'x', wav: Uint8List(0), volumePercent: 10),
        throwsA(isA<AudioEngineException>()),
      );
      await engine.setVolume(AudioLayer.ambient, 5);
      await engine.stop(AudioLayer.ambient);
      await engine.stopAll();
      await engine.dispose();
    });

    tw('the default engine of a test host is the unavailable one', (t) async {
      final app = await pumpApp(t, home: const FocusSoundScreen());
      _current = app;
      await app.settle();
      expect(app.container.read(focusAudioEngineProvider).availability,
          isA<AudioUnavailable>());
      expect(find.byKey(const ValueKey('fsound-unavailable')), findsOneWidget);
    });
  });

  group('remembering', () {
    tw('the choices come back after a restart, and nothing starts playing',
        (t) async {
      final db = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(() => t.runAsync(db.close));
      final first = FakeAudioEngine();
      final a = await open(t, first, db: db);
      await tapKey(t, 'fsound-ambient-ocean');
      await tapKey(t, 'fsound-binaural-calmFocus');
      await a.write(() async {
        await controllerOf(a).setAmbientVolume(55, commit: true);
        await controllerOf(a).setBinauralVolume(15, commit: true);
        await controllerOf(a).setTimer(45);
      });
      await a.dispose();
      await t.pumpWidget(const SizedBox());

      final second = FakeAudioEngine();
      final b = await open(t, second, db: db);
      await b.settle();
      expect(chipSelected(t, 'ocean'), isTrue);
      expect(groupValue(t), 'calmFocus');
      final s = stateOf(b);
      expect(s.ambientVolume, 55);
      expect(s.binauralVolume, 15);
      expect(s.timerMinutes, 45);
      expect(s.playing, isFalse);
      expect(second.calls, isEmpty);
    });

    tw('damaged stored values read as the defaults', (t) async {
      final db = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(() => t.runAsync(db.close));
      final a = await open(t, FakeAudioEngine(), db: db);
      final prefs = await a.write(
        () => a.container.read(preferenceStoreProvider.future),
      );
      await a.write(() async {
        await prefs.set('focus.sound.ambient', 'thunder');
        await prefs.set('focus.sound.binaural', '');
        await prefs.set('focus.sound.ambientVolume', 'loud');
        await prefs.set('focus.sound.timerMinutes', '7');
      });
      await a.dispose();
      await t.pumpWidget(const SizedBox());
      final b = await open(t, FakeAudioEngine(), db: db);
      final s = stateOf(b);
      expect(s.ambient, isNull);
      expect(s.binaural, isNull);
      expect(s.ambientVolume, 40);
      expect(s.timerMinutes, 0);
    });
  });

  group('default', () {
    tw('Use my default is off until one is saved, then restores it', (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      TfButton use() =>
          t.widget<TfButton>(find.byKey(const ValueKey('fsound-use-default')));
      expect(use().onPressed, isNull);
      expect(use().disabledReason, 'Save a default first.');
      await tapKey(t, 'fsound-ambient-cafe');
      await tapKey(t, 'fsound-binaural-deepSleep');
      await tapKey(t, 'fsound-save-default');
      await app.settle();
      expect(use().onPressed, isNotNull);
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-binaural-off');
      expect(chipSelected(t, 'rain'), isTrue);
      await tapKey(t, 'fsound-use-default');
      await app.settle();
      expect(chipSelected(t, 'cafe'), isTrue);
      expect(chipSelected(t, 'rain'), isFalse);
      expect(groupValue(t), 'deepSleep');
    });

    tw('applying the default while playing swaps the sound', (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      await tapKey(t, 'fsound-ambient-cafe');
      await tapKey(t, 'fsound-save-default');
      await app.settle();
      await tapKey(t, 'fsound-ambient-rain');
      await tapKey(t, 'fsound-toggle');
      expect(engine.playing[AudioLayer.ambient]!.soundId, 'ambient_rain');
      await tapKey(t, 'fsound-use-default');
      await app.settle();
      expect(engine.playing[AudioLayer.ambient]!.soundId, 'ambient_cafe');
    });
  });

  group('modules and entry points', () {
    tw('Focus sound goes with the Focus module', (t) async {
      expect(moduleForPath('/focus/sound'), AppModule.focus);
      expect(paletteCommandModule(PaletteCommandIds.goFocusSound),
          AppModule.focus);
      expect(const FocusSoundRoute().location, '/focus/sound');
      const hidden = ModuleSelection(hidden: {AppModule.focus});
      expect(hidden.isEnabled(moduleForPath('/focus/sound')!), isFalse);
    });

    tw('labels cover every sound and preset', (t) async {
      late AppLocalizations l10n;
      await pumpApp(
        t,
        home: Builder(builder: (context) {
          l10n = context.l10n;
          return const SizedBox();
        }),
      );
      for (final s in AmbientSound.values) {
        expect(ambientName(l10n, s), isNotEmpty);
      }
      for (final p in BinauralPreset.values) {
        expect(presetName(l10n, p), isNotEmpty);
        expect(presetNote(l10n, p), contains('Hz'));
      }
      expect(clock(65), '1:05');
      expect(clock(0), '0:00');
      expect(clock(3600), '60:00');
    });
  });

  group('keyboard', () {
    tw('Tab reaches a sound and Enter picks it, then Play starts it',
        (t) async {
      final engine = FakeAudioEngine();
      await open(t, engine);
      var guard = 0;
      bool onKey(String key) {
        final focused = FocusManager.instance.primaryFocus?.context;
        if (focused == null) return false;
        var found = false;
        focused.visitAncestorElements((e) {
          if (e.widget.key == ValueKey(key)) found = true;
          return !found;
        });
        return found;
      }

      while (!onKey('fsound-ambient-rain') && guard++ < 40) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
      }
      expect(onKey('fsound-ambient-rain'), isTrue);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(chipSelected(t, 'rain'), isTrue);
      // Shift+Tab back to Play, and activate it.
      guard = 0;
      while (!onKey('fsound-toggle') && guard++ < 12) {
        await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await t.pump();
      }
      expect(onKey('fsound-toggle'), isTrue, reason: 'Play is a tab stop');
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(engine.playing.keys, [AudioLayer.ambient]);
    });

    tw('the volume slider answers the arrow keys', (t) async {
      final engine = FakeAudioEngine();
      final app = await open(t, engine);
      var guard = 0;
      bool onSlider() =>
          FocusManager.instance.primaryFocus?.context
              ?.findAncestorWidgetOfExactType<Slider>() !=
          null;
      while (!onSlider() && guard++ < 60) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
      }
      expect(onSlider(), isTrue);
      final before = stateOf(app).ambientVolume;
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      expect(stateOf(app).ambientVolume, greaterThan(before));
    });
  });

  group('phone size and large text', () {
    for (final platform in TfPlatformKind.values) {
      tw('360 px at 2x text on ${platform.name}: playing, timer, notice',
          (t) async {
        final engine = FakeAudioEngine();
        final app = await open(t, engine,
            size: const Size(360, 700), platform: platform, textScale: 2);
        expect(t.takeException(), isNull);
        await tapKey(t, 'fsound-ambient-brown');
        await tapKey(t, 'fsound-binaural-flowState');
        await setTimerMinutes(t, 90);
        await tapKey(t, 'fsound-toggle');
        expect(t.takeException(), isNull);
        engine.failNext.add(AudioLayer.ambient);
        await tapKey(t, 'fsound-ambient-forest');
        expect(t.takeException(), isNull);
        expect(find.byKey(const ValueKey('fsound-problem')), findsOneWidget);
        await t.drag(find.byKey(const ValueKey('fsound-scroll')),
            const Offset(0, -3000));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(app.db, isNotNull);
      });

      tw('the unavailable notice fits at 360 px and 2x on ${platform.name}',
          (t) async {
        await open(
          t,
          FakeAudioEngine(availability: const AudioUnavailable('x')),
          size: const Size(360, 640),
          platform: platform,
          textScale: 2,
        );
        expect(t.takeException(), isNull);
        expect(
            find.byKey(const ValueKey('fsound-unavailable')), findsOneWidget);
      });
    }
  });
}
