/// Clock stamping, implementing `docs/specs/04-SYNC-READINESS.md` sections 5
/// and 11.
library;

import 'package:tf_domain/tf_domain.dart';

/// The four tracking values for one write.
///
/// Produced only by [SyncContext.stamp]. There is deliberately no public
/// constructor taking arbitrary values: a caller that can invent a clock
/// reading can write one that sorts before an existing row, and a merge would
/// then silently discard the newer edit.
final class Stamp {
  const Stamp._({
    required this.hlc,
    required this.updatedAt,
    required this.deviceId,
  });

  /// The ordering key.
  final Hlc hlc;

  /// Wall-clock millis UTC, for display only.
  final int updatedAt;

  /// Which install made this write.
  final DeviceId deviceId;

  /// The values as they go into SQL.
  String get hlcSql => hlc.toString();
  String get deviceSql => deviceId.toString();
}

/// Issues clock readings for this install.
///
/// One instance per database. Every write in the app draws its stamp from here,
/// which is what makes the clock monotonic across the whole process: two
/// repositories with separate clocks would each issue readings the other had
/// never seen, and the tie-break could not resolve them.
///
/// **Feature code never touches this.** It stamps inside the repository layer,
/// below anything a feature can call. Section 11 is explicit about why: if
/// writing a feature requires remembering to stamp a clock, it will eventually
/// be forgotten, and one forgotten call site is enough to corrupt a merge.
final class SyncContext {
  /// [last] seeds the clock with the newest reading already stored (see
  /// `TaskFlowDatabase.maxHlc`). Without it a restart, or a restored backup
  /// from a device whose clock ran ahead, would let this install stamp writes
  /// that sort before data it already holds.
  SyncContext({
    required this.deviceId,
    int Function()? wallClock,
    Hlc? last,
  })  : _wallClock = wallClock ?? _systemWallClock,
        _clock = HlcClock(
          deviceId: deviceId.hlcDiscriminator,
          wallClock: wallClock ?? _systemWallClock,
          last: last,
        );

  /// This install.
  final DeviceId deviceId;

  final HlcClock _clock;
  final int Function() _wallClock;

  static int _systemWallClock() => DateTime.now().millisecondsSinceEpoch;

  /// The current wall clock in millis UTC, from the same source stamps use.
  ///
  /// For domain timestamps that are values rather than tracking columns, such
  /// as a task's `completed_at`, so tests that control the clock control those
  /// too.
  int get nowMillis => _wallClock();

  /// The most recent reading issued, for tests and diagnostics.
  Hlc get lastIssued => _clock.last;

  /// A fresh stamp, advancing the clock.
  ///
  /// The physical component can only move forward, even when the device's wall
  /// clock moves backwards — which happens whenever a user corrects the date or
  /// NTP adjusts a drift. That guarantee lives in [HlcClock]; this is just its
  /// single call site.
  Stamp stamp() => Stamp._(
        hlc: _clock.issue(),
        updatedAt: _wallClock(),
        deviceId: deviceId,
      );

  /// A stamp for a row written by the legacy importer.
  ///
  /// **The one exception to "`updated_at` is the wall clock now".** The
  /// ordering key, [Stamp.hlc], is issued by this device's clock exactly as in
  /// [stamp], so a merge sees an ordinary local write. Only the display value
  /// [Stamp.updatedAt] is overridden with the legacy row's own `updatedAt`, so
  /// imported tasks sort and show by when they were last touched in the old
  /// app rather than all reading "just now". Per section 5 of the sync spec
  /// `updated_at` is display-only and never decides a conflict, so this cannot
  /// affect convergence.
  ///
  /// Reserved for `ImportWriter`; no feature code has a reason to call it.
  Stamp importStamp({required int updatedAtMillis}) {
    if (updatedAtMillis < 0) {
      throw ArgumentError.value(
        updatedAtMillis,
        'updatedAtMillis',
        'cannot be negative',
      );
    }
    return Stamp._(
      hlc: _clock.issue(),
      updatedAt: updatedAtMillis,
      deviceId: deviceId,
    );
  }

  /// Folds a clock reading observed from another device into this one.
  ///
  /// Called when merging, so that this device's next write sorts after anything
  /// it has already seen. Without it, a device that received a remote edit
  /// could issue a reading that sorts before it and appear to be older.
  void observe(Hlc remote) => _clock.observe(remote);
}
