/// State of the guided tour (P15-T08): whether it runs, which step it is on,
/// and whether the first-run offer is still owed on this device.
///
/// * **Never in the way.** The tour is an overlay that lets every tap
///   through; Skip, Escape and Done end it at any step.
/// * **Offered once.** After setup is done (or skipped), a small card offers
///   the tour. Starting, finishing, skipping or "Not now" all store
///   [tourSeenKey], so the card never comes back; Help replays it any time.
/// * **Per device**, like the setup marker: a phone and a computer have
///   different chrome, so each offers its own tour.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/data_providers.dart' show preferenceStoreProvider;
import '../../di/providers.dart' show clockProvider;
import '../onboarding/onboarding_providers.dart';
import 'tour_steps.dart';

/// Device preference: ISO time the tour was started, finished or declined.
const tourSeenKey = 'tour.seen_at';

/// Whether this build offers the tour on first run. Off in tests (so no test
/// meets the card by accident); `main` turns it on. Help can start the tour
/// either way.
final tourOfferEnabledProvider = Provider<bool>((ref) => false);

/// Whether the first-run card should show now: offered by this build, setup
/// done, and never seen on this device. A store that cannot be read says no.
final tourOfferProvider = FutureProvider<bool>((ref) async {
  if (!ref.watch(tourOfferEnabledProvider)) return false;
  final setupDone = await ref.watch(onboardingStatusProvider.future);
  if (!setupDone) return false;
  try {
    final prefs = await ref.watch(preferenceStoreProvider.future);
    return await prefs.get(tourSeenKey) == null;
  } on Object {
    return false;
  }
});

final class TourState {
  const TourState({this.steps = const [], this.index = 0});

  /// Not running.
  static const TourState idle = TourState();

  /// The steps of this run; empty when the tour is not running.
  final List<TourStep> steps;
  final int index;

  bool get running => steps.isNotEmpty;
  TourStep? get step => running ? steps[index] : null;
  bool get first => index == 0;
  bool get last => running && index == steps.length - 1;
}

final tourControllerProvider =
    NotifierProvider<TourController, TourState>(TourController.new);

class TourController extends Notifier<TourState> {
  @override
  TourState build() => TourState.idle;

  /// Starts at the first step, with the steps the visible modules allow.
  void start() {
    final steps = tourStepsFor(ref.read(visibleDestinationsProvider));
    state = TourState(steps: steps);
    _markSeen();
  }

  void next() {
    if (!state.running) return;
    if (state.last) {
      finish();
      return;
    }
    state = TourState(steps: state.steps, index: state.index + 1);
  }

  void back() {
    if (!state.running || state.first) return;
    state = TourState(steps: state.steps, index: state.index - 1);
  }

  /// Ends the tour from any step (Skip, Escape, Done).
  void finish() {
    if (!state.running) return;
    state = TourState.idle;
  }

  /// "Not now" on the first-run card.
  void decline() => _markSeen();

  void _markSeen() {
    // Fire and forget: a failed write only means the card may show again.
    Future<void>(() async {
      try {
        final prefs = await ref.read(preferenceStoreProvider.future);
        await prefs.set(
          tourSeenKey,
          ref.read(clockProvider)().toUtc().toIso8601String(),
        );
      } on Object {
        // Nothing to undo.
      }
      if (ref.mounted) ref.invalidate(tourOfferProvider);
    });
  }
}
