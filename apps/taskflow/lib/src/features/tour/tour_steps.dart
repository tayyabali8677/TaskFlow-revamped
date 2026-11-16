/// The guided tour (S-93, C-53, P15-T08): which steps there are, what each
/// one points at, and which steps a hidden module removes.
///
/// Pure Dart over [AppLocalizations]: no widgets, no storage. The overlay
/// finds a step's target through [TourTarget]; a step whose target is not on
/// screen still shows, centred, and says so.
library;

import 'package:tf_ui/tf_ui.dart' show TfDestination;

import '../../di/platform.dart';
import '../../l10n/l10n.dart';

/// A piece of the shell a step can point at. The shells mark each one with a
/// `TourAnchor`.
enum TourTarget {
  /// The sidebar (desktop) or the bottom bar (Android).
  navigation,

  /// "New" in the top bar (desktop) or the add button (Android).
  capture,

  /// The search field (desktop) or the search button (Android).
  search,

  /// The Focus destination in the navigation.
  focus,
}

final class TourStep {
  const TourStep({
    required this.id,
    required this.title,
    required this.body,
    this.target,
    this.destination,
  });

  /// Stable, for tests and keys.
  final String id;
  final String Function(AppLocalizations l10n) title;
  final String Function(AppLocalizations l10n, TfPlatformKind platform) body;

  /// What the step points at; null for a step that points at nothing.
  final TourTarget? target;

  /// The destination the step is about. When that destination's module is
  /// hidden, the step is left out.
  final TfDestination? destination;
}

/// Every step, in order.
final List<TourStep> tourSteps = [
  TourStep(
    id: 'welcome',
    title: (l10n) => l10n.tourWelcomeTitle,
    body: (l10n, _) => l10n.tourWelcomeBody,
  ),
  TourStep(
    id: 'navigation',
    target: TourTarget.navigation,
    title: (l10n) => l10n.tourNavTitle,
    body: (l10n, p) => p == TfPlatformKind.android
        ? l10n.tourNavBodyAndroid
        : l10n.tourNavBodyDesktop,
  ),
  TourStep(
    id: 'capture',
    target: TourTarget.capture,
    title: (l10n) => l10n.tourCaptureTitle,
    body: (l10n, p) => p == TfPlatformKind.android
        ? l10n.tourCaptureBodyAndroid
        : l10n.tourCaptureBodyDesktop,
  ),
  TourStep(
    id: 'search',
    target: TourTarget.search,
    title: (l10n) => l10n.tourSearchTitle,
    body: (l10n, p) => p == TfPlatformKind.android
        ? l10n.tourSearchBodyAndroid
        : l10n.tourSearchBodyDesktop,
  ),
  TourStep(
    id: 'focus',
    target: TourTarget.focus,
    destination: TfDestination.focus,
    title: (l10n) => l10n.tourFocusTitle,
    body: (l10n, _) => l10n.tourFocusBody,
  ),
  TourStep(
    id: 'replay',
    title: (l10n) => l10n.tourReplayTitle,
    body: (l10n, _) => l10n.tourReplayBody,
  ),
];

/// The steps for a person who sees [visible]: a step about a hidden
/// destination is left out, everything else keeps its order.
List<TourStep> tourStepsFor(Set<TfDestination> visible) => [
      for (final s in tourSteps)
        if (s.destination == null || visible.contains(s.destination)) s,
    ];
