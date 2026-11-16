/// The platform seam of the distraction blocker (P7-T33).
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. Tests override [blockerPlatformProvider] with `FakeBlockerPlatform`.
/// This build has no enforcing implementation, so the default says, through
/// its capabilities, that nothing can be blocked.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/blocker/blocker_platform.dart';

/// What can enforce a block on this device. Stopped with the container.
final blockerPlatformProvider = Provider<BlockerPlatform>((ref) {
  const platform = UnavailableBlockerPlatform();
  ref.onDispose(() => unawaited(platform.stopEnforcing()));
  return platform;
});

/// Starts the one-shot timer that wakes the blocker at its schedule's next
/// start or end (P16-K6). Tests replace it to fire it by hand.
typedef BlockerTimer = Timer Function(Duration wait, void Function() fire);

final blockerScheduleTimerProvider = Provider<BlockerTimer>((ref) => Timer.new);
