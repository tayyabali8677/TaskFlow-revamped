/// The queue behind the celebration overlay (S-75).
///
/// **Only local events celebrate.** The controller listens to
/// `RpgAwarder.outcomes`, which carries the awards the awarder wrote for a
/// LOCAL event. A row that arrives by sync never goes through the awarder, so
/// a phone does not show thirty celebrations after its first sync.
///
/// **Queued by design.** Events go through tf_domain's `CelebrationQueue`:
/// priority order (level up, season, badge, card, challenge, streak, combo,
/// XP), coalescing of repeated XP, combo and level events, and a cap on how
/// many are waiting. One is visible at a time; each leaves after its time, or
/// when dismissed, and the next takes its place.
///
/// The queue is disabled (and emptied) when celebrations are switched off on
/// this device.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/rpg_providers.dart';
import 'progression_providers.dart';

/// The wall clock of the queue. Separate from the app clock because the
/// queue's time must really pass; tests override it.
final celebrationClockProvider =
    Provider<DateTime Function()>((ref) => DateTime.now);

class CelebrationController extends Notifier<CelebrationQueue> {
  Timer? _timer;

  DateTime _now() => ref.read(celebrationClockProvider)();

  @override
  CelebrationQueue build() {
    final enabled =
        ref.watch(celebrationsEnabledProvider).asData?.value ?? true;
    final sub = ref.watch(rpgAwarderProvider).outcomes.listen(
          _onOutcome,
          onError: (_) {},
        );
    ref.onDispose(() {
      sub.cancel();
      _timer?.cancel();
    });
    return CelebrationQueue(enabled: enabled);
  }

  void _onOutcome(AwardOutcome outcome) {
    enqueue(
      CelebrationFactory.fromOutcome(
        levelBefore: outcome.levelBefore,
        levelAfter: outcome.levelAfter,
        newRecords: outcome.records,
        newBadges: outcome.newBadges,
        newCards: outcome.newCards,
      ),
    );
  }

  /// Adds [events] (also used for events the screens raise themselves, such
  /// as the last day of the 66-day program).
  void enqueue(Iterable<CelebrationEvent> events) {
    state = state.enqueue(events, now: _now());
    _schedule();
  }

  /// Dismisses the visible event with [key] and shows the next.
  void dismiss(String key) {
    state = state.dismiss(key, _now());
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    final expiry = state.nextExpiry;
    if (expiry == null) return;
    var wait = expiry.difference(_now());
    if (wait < const Duration(milliseconds: 1)) {
      wait = const Duration(milliseconds: 1);
    }
    _timer = Timer(wait, () {
      state = state.tick(_now());
      _schedule();
    });
  }
}

final celebrationControllerProvider =
    NotifierProvider<CelebrationController, CelebrationQueue>(
  CelebrationController.new,
);
