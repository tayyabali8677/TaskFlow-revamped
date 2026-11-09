/// What Focus sound is doing, and the only code that drives the engine
/// (P7-T32, S-49).
///
/// **Never breaks the timer.** Every engine call is wrapped: a sound that
/// cannot start or change stops the sound, sets a notice, and returns. Nothing
/// here throws to a caller, and nothing here touches the focus timer.
///
/// **Lives for the whole session of the app.** The controller is not
/// auto-disposed, so a sound keeps playing when the person leaves the screen
/// and the countdown of the sleep timer keeps running.
///
/// **Remembers.** The selection, the two volumes and the timer length are
/// stored as device preferences as they change and read back on start, so a
/// relaunch (or the process being killed) brings the same choices back. It
/// does not start playing by itself. A default can be saved and applied.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../audio/focus_audio_engine.dart';
import '../../../di/audio_providers.dart';
import '../../../di/data_providers.dart' show preferenceStoreProvider;

/// Sleep timer lengths in minutes; 0 is off.
const List<int> soundTimerOptions = [0, 15, 30, 45, 60, 90];

const int defaultAmbientVolume = 40;
const int defaultBinauralVolume = 25;

const String _kAmbient = 'focus.sound.ambient';
const String _kBinaural = 'focus.sound.binaural';
const String _kAmbientVolume = 'focus.sound.ambientVolume';
const String _kBinauralVolume = 'focus.sound.binauralVolume';
const String _kTimer = 'focus.sound.timerMinutes';
const String _kDefault = 'focus.sound.default';

/// Why the sound is not playing although it was asked to.
enum SoundProblem {
  /// The engine could not start or change a sound.
  couldNotPlay,
}

final class FocusSoundState {
  const FocusSoundState({
    this.ambient,
    this.binaural,
    this.ambientVolume = defaultAmbientVolume,
    this.binauralVolume = defaultBinauralVolume,
    this.timerMinutes = 0,
    this.playing = false,
    this.remainingSeconds,
    this.problem,
    this.endedByTimer = false,
    this.available = true,
    this.hasDefault = false,
  });

  final AmbientSound? ambient;
  final BinauralPreset? binaural;

  /// 0..100.
  final int ambientVolume;
  final int binauralVolume;

  /// 0 for no timer.
  final int timerMinutes;
  final bool playing;

  /// Seconds left on the sleep timer while playing with one set.
  final int? remainingSeconds;
  final SoundProblem? problem;

  /// The last stop was the sleep timer running out.
  final bool endedByTimer;

  /// Whether this build can play sound at all.
  final bool available;
  final bool hasDefault;

  bool get hasSelection => ambient != null || binaural != null;

  FocusSoundState copyWith({
    AmbientSound? ambient,
    bool clearAmbient = false,
    BinauralPreset? binaural,
    bool clearBinaural = false,
    int? ambientVolume,
    int? binauralVolume,
    int? timerMinutes,
    bool? playing,
    int? remainingSeconds,
    bool clearRemaining = false,
    SoundProblem? problem,
    bool clearProblem = false,
    bool? endedByTimer,
    bool? hasDefault,
  }) =>
      FocusSoundState(
        ambient: clearAmbient ? null : ambient ?? this.ambient,
        binaural: clearBinaural ? null : binaural ?? this.binaural,
        ambientVolume: ambientVolume ?? this.ambientVolume,
        binauralVolume: binauralVolume ?? this.binauralVolume,
        timerMinutes: timerMinutes ?? this.timerMinutes,
        playing: playing ?? this.playing,
        remainingSeconds:
            clearRemaining ? null : remainingSeconds ?? this.remainingSeconds,
        problem: clearProblem ? null : problem ?? this.problem,
        endedByTimer: endedByTimer ?? this.endedByTimer,
        available: available,
        hasDefault: hasDefault ?? this.hasDefault,
      );
}

int _clampVolume(int v) => v.clamp(0, 100);

final focusSoundProvider =
    NotifierProvider<FocusSoundController, FocusSoundState>(
  FocusSoundController.new,
);

class FocusSoundController extends Notifier<FocusSoundState> {
  late FocusAudioEngine _engine;
  Timer? _timer;
  final Map<String, Uint8List> _wavs = {};

  /// Set once the person changes anything, so a slow read of the stored
  /// choices never overwrites what they just did.
  bool _touched = false;

  @override
  FocusSoundState build() {
    final engine = ref.read(focusAudioEngineProvider);
    _engine = engine;
    ref.onDispose(() {
      _timer?.cancel();
      unawaited(_quiet(engine.stopAll));
    });
    unawaited(_restore());
    return FocusSoundState(available: engine.availability is AudioAvailable);
  }

  // ─── Storage ──────────────────────────────────────────────────────────

  Future<void> _restore() async {
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      final ambient = AmbientSound.fromName(await prefs.get(_kAmbient));
      final binaural = BinauralPreset.fromName(await prefs.get(_kBinaural));
      final av = int.tryParse(await prefs.get(_kAmbientVolume) ?? '');
      final bv = int.tryParse(await prefs.get(_kBinauralVolume) ?? '');
      final timer = int.tryParse(await prefs.get(_kTimer) ?? '');
      final hasDefault = (await prefs.get(_kDefault)) != null;
      if (!ref.mounted) return;
      if (_touched) {
        state = state.copyWith(hasDefault: hasDefault);
        return;
      }
      state = state.copyWith(
        ambient: ambient,
        binaural: binaural,
        ambientVolume: av == null ? null : _clampVolume(av),
        binauralVolume: bv == null ? null : _clampVolume(bv),
        timerMinutes: soundTimerOptions.contains(timer) ? timer : null,
        hasDefault: hasDefault,
      );
    } on Object {
      // Remembering is a convenience; the defaults are fine.
    }
  }

  Future<void> _save(String key, String? value) async {
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      if (value == null) {
        await prefs.remove(key);
      } else {
        await prefs.set(key, value);
      }
    } on Object {
      // See _restore.
    }
  }

  // ─── Choosing ─────────────────────────────────────────────────────────

  /// Chooses the ambient sound, or none. While playing, the sound changes at
  /// once.
  Future<void> selectAmbient(AmbientSound? sound) async {
    _touched = true;
    state = sound == null
        ? state.copyWith(clearAmbient: true)
        : state.copyWith(ambient: sound);
    unawaited(_save(_kAmbient, sound?.name));
    await _applyLayer(AudioLayer.ambient);
  }

  Future<void> selectBinaural(BinauralPreset? preset) async {
    _touched = true;
    state = preset == null
        ? state.copyWith(clearBinaural: true)
        : state.copyWith(binaural: preset);
    unawaited(_save(_kBinaural, preset?.name));
    await _applyLayer(AudioLayer.binaural);
  }

  /// Live volume while the slider moves; [commit] stores it.
  Future<void> setAmbientVolume(int percent, {bool commit = false}) async {
    _touched = true;
    final v = _clampVolume(percent);
    state = state.copyWith(ambientVolume: v);
    if (commit) unawaited(_save(_kAmbientVolume, '$v'));
    if (state.playing && state.ambient != null) {
      await _guard(() => _engine.setVolume(AudioLayer.ambient, v));
    }
  }

  Future<void> setBinauralVolume(int percent, {bool commit = false}) async {
    _touched = true;
    final v = _clampVolume(percent);
    state = state.copyWith(binauralVolume: v);
    if (commit) unawaited(_save(_kBinauralVolume, '$v'));
    if (state.playing && state.binaural != null) {
      await _guard(() => _engine.setVolume(AudioLayer.binaural, v));
    }
  }

  /// Sets the sleep timer; while playing, it restarts from the new length.
  Future<void> setTimer(int minutes) async {
    if (!soundTimerOptions.contains(minutes)) return;
    _touched = true;
    state = state.copyWith(timerMinutes: minutes);
    unawaited(_save(_kTimer, '$minutes'));
    if (state.playing) _startTimer();
  }

  // ─── Playing ──────────────────────────────────────────────────────────

  Future<void> toggle() => state.playing ? stop() : play();

  /// Starts what is selected. Does nothing when nothing is selected or the
  /// build cannot play.
  Future<void> play() async {
    _touched = true;
    if (!state.available || !state.hasSelection || state.playing) return;
    state = state.copyWith(
      playing: true,
      clearProblem: true,
      endedByTimer: false,
    );
    final ok = await _startLayers();
    if (!ok) return;
    _startTimer();
  }

  Future<void> stop() async {
    _touched = true;
    _timer?.cancel();
    _timer = null;
    state = state.copyWith(
      playing: false,
      clearRemaining: true,
      endedByTimer: false,
    );
    await _guard(_engine.stopAll);
  }

  Future<bool> _startLayers() async {
    try {
      for (final layer in AudioLayer.values) {
        await _playLayer(layer);
      }
      return true;
    } on Object {
      await _fail();
      return false;
    }
  }

  /// Starts or stops one layer to match the selection while playing.
  Future<void> _applyLayer(AudioLayer layer) async {
    if (!state.playing) return;
    final selected = layer == AudioLayer.ambient
        ? state.ambient != null
        : state.binaural != null;
    try {
      if (selected) {
        await _playLayer(layer);
      } else {
        await _engine.stop(layer);
      }
    } on Object {
      await _fail();
      return;
    }
    if (!state.hasSelection) await stop();
  }

  Future<void> _playLayer(AudioLayer layer) async {
    final String id;
    final Uint8List wav;
    final int volume;
    switch (layer) {
      case AudioLayer.ambient:
        final sound = state.ambient;
        if (sound == null) return;
        id = 'ambient_${sound.name}';
        wav = _wavs.putIfAbsent(id, () => ambientLoopWav(sound));
        volume = state.ambientVolume;
      case AudioLayer.binaural:
        final preset = state.binaural;
        if (preset == null) return;
        id = 'binaural_${preset.name}';
        wav = _wavs.putIfAbsent(id, () => binauralLoopWav(preset));
        volume = state.binauralVolume;
    }
    await _engine.play(layer, soundId: id, wav: wav, volumePercent: volume);
  }

  Future<void> _fail() async {
    _timer?.cancel();
    _timer = null;
    await _quiet(_engine.stopAll);
    if (!ref.mounted) return;
    state = state.copyWith(
      playing: false,
      clearRemaining: true,
      problem: SoundProblem.couldNotPlay,
    );
  }

  void dismissProblem() {
    if (state.problem != null) state = state.copyWith(clearProblem: true);
  }

  Future<void> _guard(Future<void> Function() call) async {
    try {
      await call();
    } on Object {
      await _fail();
    }
  }

  static Future<void> _quiet(Future<void> Function() call) async {
    try {
      await call();
    } on Object {
      // Stopping on the way out or after a failure: nothing more to do.
    }
  }

  // ─── Sleep timer ──────────────────────────────────────────────────────

  void _startTimer() {
    _timer?.cancel();
    _timer = null;
    final minutes = state.timerMinutes;
    if (minutes <= 0) {
      state = state.copyWith(clearRemaining: true);
      return;
    }
    state = state.copyWith(remainingSeconds: minutes * 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = (state.remainingSeconds ?? 0) - 1;
      if (left <= 0) {
        unawaited(_timerEnded());
      } else {
        state = state.copyWith(remainingSeconds: left);
      }
    });
  }

  Future<void> _timerEnded() async {
    _timer?.cancel();
    _timer = null;
    state = state.copyWith(
      playing: false,
      clearRemaining: true,
      endedByTimer: true,
    );
    await _guard(_engine.stopAll);
  }

  // ─── Default ──────────────────────────────────────────────────────────

  /// Keeps the current choices as the default.
  Future<void> saveDefault() async {
    _touched = true;
    final s = state;
    await _save(
      _kDefault,
      jsonEncode({
        'ambient': s.ambient?.name,
        'binaural': s.binaural?.name,
        'ambientVolume': s.ambientVolume,
        'binauralVolume': s.binauralVolume,
        'timerMinutes': s.timerMinutes,
      }),
    );
    if (ref.mounted) state = state.copyWith(hasDefault: true);
  }

  /// Makes the saved default the current choices; while playing, the sound
  /// follows.
  Future<void> applyDefault() async {
    _touched = true;
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      final raw = await prefs.get(_kDefault);
      if (raw == null) return;
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return;
      final ambient = AmbientSound.fromName(json['ambient'] as String?);
      final binaural = BinauralPreset.fromName(json['binaural'] as String?);
      final av = json['ambientVolume'];
      final bv = json['binauralVolume'];
      final timer = json['timerMinutes'];
      if (!ref.mounted) return;
      state = FocusSoundState(
        ambient: ambient,
        binaural: binaural,
        ambientVolume: av is int ? _clampVolume(av) : state.ambientVolume,
        binauralVolume: bv is int ? _clampVolume(bv) : state.binauralVolume,
        timerMinutes: timer is int && soundTimerOptions.contains(timer)
            ? timer
            : state.timerMinutes,
        playing: state.playing,
        remainingSeconds: state.remainingSeconds,
        available: state.available,
        hasDefault: true,
      );
      unawaited(_save(_kAmbient, ambient?.name));
      unawaited(_save(_kBinaural, binaural?.name));
      unawaited(_save(_kAmbientVolume, '${state.ambientVolume}'));
      unawaited(_save(_kBinauralVolume, '${state.binauralVolume}'));
      unawaited(_save(_kTimer, '${state.timerMinutes}'));
      if (state.playing) {
        await _applyLayer(AudioLayer.ambient);
        await _applyLayer(AudioLayer.binaural);
        if (state.playing) _startTimer();
      }
    } on Object {
      // A damaged default is ignored: the current choices stay.
    }
  }
}
