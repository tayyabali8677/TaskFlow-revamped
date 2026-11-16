/// The seam between the distraction blocker and the operating system (P7-T33,
/// plan rule O-10).
///
/// Everything that could enforce a block (reading which app is in front,
/// sending the person home, covering a window) lives behind
/// [BlockerPlatform]. This build ships [UnavailableBlockerPlatform]: it says,
/// through [BlockerCapabilities], that nothing can be blocked, and every
/// other method is a harmless no-op. The screen reads that answer and shows
/// "not available in this build"; it never offers a switch that does nothing.
///
/// On Android, `AndroidBlockerPlatform` (P15-T11, decision D-14) enforces
/// app blocking with usage access and a draw-over-apps notice; Windows keeps
/// the unavailable answer. See `docs/superpowers/specs/2026-11-09-blocker-spike.md`.
library;

import 'package:tf_domain/tf_domain.dart';

/// An app the person can choose for the blocklist.
final class LaunchableApp {
  const LaunchableApp(this.package, this.label);

  /// The Android package name, the blocklist pattern.
  final String package;

  /// What the launcher calls it.
  final String label;
}

/// The words of the notice that covers a blocked app, in the person's
/// language (the native side has no strings of its own).
final class BlockScreenWords {
  const BlockScreenWords({
    required this.title,
    required this.body,
    required this.back,
  });

  final String title;
  final String body;
  final String back;
}

abstract interface class BlockerPlatform {
  /// What this build can enforce right now, including permissions still to
  /// be granted. Asked again when the app resumes, because granting happens
  /// in a system page the person leaves the app to open.
  Future<BlockerCapabilities> capabilities();

  /// Opens the system page where [permission] is granted. False when no page
  /// could be opened.
  Future<bool> openPermissionSettings(BlockerPermission permission);

  /// Starts enforcing [list], covering a blocked app with a notice in
  /// [words]. True only when enforcement is really running.
  Future<bool> startEnforcing(Blocklist list, {BlockScreenWords? words});

  /// The apps a person can open from the launcher, for the app picker.
  /// Empty where apps cannot be listed.
  Future<List<LaunchableApp>> launchableApps();

  /// Lets blocked things through while [override] is open, or enforces again
  /// when null.
  Future<void> setOverride(BlockerOverride? override);

  /// Stops enforcing. Safe to call when nothing is running.
  Future<void> stopEnforcing();
}

/// The shipped implementation: nothing can be blocked.
final class UnavailableBlockerPlatform implements BlockerPlatform {
  const UnavailableBlockerPlatform();

  @override
  Future<BlockerCapabilities> capabilities() async =>
      BlockerCapabilities.unavailable;

  @override
  Future<bool> openPermissionSettings(BlockerPermission permission) async =>
      false;

  @override
  Future<bool> startEnforcing(Blocklist list,
          {BlockScreenWords? words}) async =>
      false;

  @override
  Future<List<LaunchableApp>> launchableApps() async => const [];

  @override
  Future<void> setOverride(BlockerOverride? override) async {}

  @override
  Future<void> stopEnforcing() async {}
}
