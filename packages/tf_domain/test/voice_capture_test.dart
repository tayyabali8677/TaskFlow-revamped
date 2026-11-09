import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

const _can = VoiceCapabilities(available: true, engine: 'fake');

VoiceCaptureStateMachine _listening() {
  final m = VoiceCaptureStateMachine();
  expect(
    m.start(capabilities: _can, permission: VoicePermission.granted),
    isTrue,
  );
  return m;
}

/// One machine in each of the nine states.
Map<VoiceCaptureState, VoiceCaptureStateMachine> _oneInEach() {
  final idle = VoiceCaptureStateMachine();
  final request = VoiceCaptureStateMachine()
    ..start(capabilities: _can, permission: VoicePermission.notAsked);
  final listening = _listening();
  final understanding = _listening()..heard('buy mi');
  final transcribing = _listening()
    ..heard('buy milk')
    ..stop();
  final review = _listening()
    ..heard('buy milk')
    ..finalText('buy milk');
  final none = _listening()..noSpeech();
  final denied = VoiceCaptureStateMachine()
    ..start(capabilities: _can, permission: VoicePermission.deniedForever);
  final unavailable = VoiceCaptureStateMachine()
    ..start(
      capabilities: VoiceCapabilities.unavailable,
      permission: VoicePermission.granted,
    );
  return {
    VoiceCaptureState.idle: idle,
    VoiceCaptureState.permissionRequest: request,
    VoiceCaptureState.listening: listening,
    VoiceCaptureState.understanding: understanding,
    VoiceCaptureState.transcribing: transcribing,
    VoiceCaptureState.review: review,
    VoiceCaptureState.noSpeech: none,
    VoiceCaptureState.permissionDenied: denied,
    VoiceCaptureState.unavailable: unavailable,
  };
}

void main() {
  group('reaching every state', () {
    test('all nine are reachable and report themselves', () {
      final all = _oneInEach();
      expect(all.length, VoiceCaptureState.values.length);
      for (final entry in all.entries) {
        expect(entry.value.state, entry.key);
      }
    });

    test('start: an unavailable build says so before asking for anything', () {
      final m = VoiceCaptureStateMachine();
      expect(
        m.start(
          capabilities: VoiceCapabilities.unavailable,
          permission: VoicePermission.notAsked,
        ),
        isTrue,
      );
      expect(m.state, VoiceCaptureState.unavailable);
      expect(m.snapshot.reason, VoiceUnavailableReason.notInThisBuild);
    });

    test('start: permission decides between asking, listening and blocked', () {
      VoiceSnapshot after(VoicePermission p) {
        final m = VoiceCaptureStateMachine()
          ..start(capabilities: _can, permission: p);
        return m.snapshot;
      }

      expect(after(VoicePermission.notAsked).state,
          VoiceCaptureState.permissionRequest);
      expect(after(VoicePermission.denied).state,
          VoiceCaptureState.permissionRequest);
      expect(after(VoicePermission.granted).state, VoiceCaptureState.listening);
      final blocked = after(VoicePermission.deniedForever);
      expect(blocked.state, VoiceCaptureState.permissionDenied);
      expect(blocked.blocked, isTrue);
    });

    test('permission result: granted listens, refusal is a dead end', () {
      var m = VoiceCaptureStateMachine()
        ..start(capabilities: _can, permission: VoicePermission.notAsked);
      expect(m.permissionResult(VoicePermission.granted), isTrue);
      expect(m.state, VoiceCaptureState.listening);

      m = VoiceCaptureStateMachine()
        ..start(capabilities: _can, permission: VoicePermission.notAsked);
      m.permissionResult(VoicePermission.denied);
      expect(m.state, VoiceCaptureState.permissionDenied);
      expect(m.snapshot.blocked, isFalse);

      m = VoiceCaptureStateMachine()
        ..start(capabilities: _can, permission: VoicePermission.notAsked);
      m.permissionResult(VoicePermission.deniedForever);
      expect(m.snapshot.blocked, isTrue);
    });

    test('a denied or unavailable dead end can try again', () {
      final m = VoiceCaptureStateMachine()
        ..start(capabilities: _can, permission: VoicePermission.deniedForever);
      expect(
        m.start(capabilities: _can, permission: VoicePermission.granted),
        isTrue,
      );
      expect(m.state, VoiceCaptureState.listening);
    });
  });

  group('listening to review', () {
    test('level and elapsed update while listening and are clamped', () {
      final m = _listening();
      expect(m.level(0.4, const Duration(seconds: 2)), isTrue);
      expect(m.snapshot.level, 0.4);
      expect(m.snapshot.elapsed, const Duration(seconds: 2));
      m.level(7, const Duration(seconds: 3));
      expect(m.snapshot.level, 1);
      m.level(-1, const Duration(seconds: 3));
      expect(m.snapshot.level, 0);
    });

    test('partial text moves to understanding and keeps updating', () {
      final m = _listening();
      expect(m.heard('call'), isTrue);
      expect(m.state, VoiceCaptureState.understanding);
      m.heard('call mum tomorrow');
      expect(m.snapshot.partial, 'call mum tomorrow');
      expect(m.level(0.5, const Duration(seconds: 1)), isTrue);
    });

    test('stop starts transcribing with progress; final text opens review', () {
      final m = _listening()..heard('call mum');
      expect(m.stop(), isTrue);
      expect(m.state, VoiceCaptureState.transcribing);
      expect(m.snapshot.progress, 0);
      expect(m.progress(0.6), isTrue);
      expect(m.snapshot.progress, 0.6);
      m.progress(2);
      expect(m.snapshot.progress, 1);
      expect(m.finalText('  Call mum tomorrow  '), isTrue);
      expect(m.state, VoiceCaptureState.review);
      expect(m.snapshot.transcript, 'Call mum tomorrow');
    });

    test('blank final text is no speech, from any working state', () {
      for (final build in <VoiceCaptureStateMachine Function()>[
        _listening,
        () => _listening()..heard('x'),
        () => _listening()
          ..heard('x')
          ..stop(),
      ]) {
        final m = build();
        expect(m.finalText('   '), isTrue);
        expect(m.state, VoiceCaptureState.noSpeech);
      }
    });

    test('an engine may deliver the final text without a stop', () {
      final m = _listening();
      expect(m.finalText('done'), isTrue);
      expect(m.state, VoiceCaptureState.review);
    });

    test('an engine failure is unavailable with a reason', () {
      final m = _listening()..heard('x');
      expect(m.failed(), isTrue);
      expect(m.state, VoiceCaptureState.unavailable);
      expect(m.snapshot.reason, VoiceUnavailableReason.engineFailed);
    });
  });

  group('interruptions keep what was heard', () {
    test('words already heard open in review, editable', () {
      final m = _listening()..heard('book the dentist');
      expect(m.interrupted(), isTrue);
      expect(m.state, VoiceCaptureState.review);
      expect(m.snapshot.transcript, 'book the dentist');
    });

    test('nothing heard is no speech', () {
      final m = _listening();
      m.interrupted();
      expect(m.state, VoiceCaptureState.noSpeech);
    });

    test('an interruption while transcribing keeps the partial too', () {
      final m = _listening()
        ..heard('water the plants')
        ..stop();
      m.interrupted();
      expect(m.state, VoiceCaptureState.review);
      expect(m.snapshot.transcript, 'water the plants');
    });
  });

  group('review and confirm', () {
    test('editing changes the text and nothing is produced', () {
      final m = _listening()..finalText('buy milk');
      expect(m.edit('buy oat milk'), isTrue);
      expect(m.snapshot.transcript, 'buy oat milk');
      expect(m.state, VoiceCaptureState.review);
    });

    test('confirm returns the trimmed text once and goes idle', () {
      final m = _listening()..finalText('buy milk');
      m.edit('  buy oat milk ');
      expect(m.confirm(), 'buy oat milk');
      expect(m.state, VoiceCaptureState.idle);
      expect(m.confirm(), isNull);
    });

    test('a blank edit cannot be confirmed', () {
      final m = _listening()..finalText('buy milk');
      m.edit('   ');
      expect(m.confirm(), isNull);
      expect(m.state, VoiceCaptureState.review);
    });

    test('confirm yields nothing from any state but review', () {
      for (final entry in _oneInEach().entries) {
        if (entry.key == VoiceCaptureState.review) continue;
        final before = entry.value.snapshot.state;
        expect(entry.value.confirm(), isNull, reason: entry.key.name);
        expect(entry.value.state, before, reason: entry.key.name);
      }
    });

    test('edit is refused outside review', () {
      for (final entry in _oneInEach().entries) {
        if (entry.key == VoiceCaptureState.review) continue;
        expect(entry.value.edit('x'), isFalse, reason: entry.key.name);
      }
    });
  });

  group('cancel and refused transitions', () {
    test('cancel returns to idle from every state and drops the text', () {
      for (final entry in _oneInEach().entries) {
        entry.value.cancel();
        expect(entry.value.state, VoiceCaptureState.idle,
            reason: entry.key.name);
        expect(entry.value.snapshot.transcript, isEmpty);
        expect(entry.value.snapshot.partial, isEmpty);
      }
    });

    test('events that do not fit the state are refused and change nothing', () {
      final idle = VoiceCaptureStateMachine();
      expect(idle.level(0.5, Duration.zero), isFalse);
      expect(idle.heard('x'), isFalse);
      expect(idle.stop(), isFalse);
      expect(idle.progress(0.5), isFalse);
      expect(idle.finalText('x'), isFalse);
      expect(idle.noSpeech(), isFalse);
      expect(idle.interrupted(), isFalse);
      expect(idle.failed(), isFalse);
      expect(idle.permissionResult(VoicePermission.granted), isFalse);
      expect(idle.state, VoiceCaptureState.idle);

      final review = _listening()..finalText('hello');
      expect(review.heard('other'), isFalse);
      expect(review.stop(), isFalse);
      expect(review.finalText('x'), isFalse);
      expect(
        review.start(capabilities: _can, permission: VoicePermission.granted),
        isFalse,
      );
      expect(review.snapshot.transcript, 'hello');

      final listening = _listening();
      expect(listening.progress(0.5), isFalse);
      expect(
        listening.start(
            capabilities: _can, permission: VoicePermission.granted),
        isFalse,
      );
      expect(listening.permissionResult(VoicePermission.granted), isFalse);
    });

    test('no speech can try again', () {
      final m = _listening()..noSpeech();
      expect(
        m.start(capabilities: _can, permission: VoicePermission.granted),
        isTrue,
      );
      expect(m.state, VoiceCaptureState.listening);
    });
  });
}
