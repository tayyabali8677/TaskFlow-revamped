import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'platform.g.dart';

/// Which chrome family the app presents: sidebar (desktop) or bottom bar
/// (Android).
///
/// Decided by platform, never by window width (`00-STAGE-A-DECISIONS.md`
/// section 2.2; the app scaffold spec section 3). Window width only decides
/// how the desktop sidebar is shown, expanded or as a rail.
enum TfPlatformKind {
  desktop,
  android;

  /// The value stored in `device.platform`.
  String get deviceColumnValue => switch (this) {
        TfPlatformKind.desktop => 'windows',
        TfPlatformKind.android => 'android',
      };
}

/// Maps a Flutter platform to a [TfPlatformKind].
///
/// Android is the only phone-shaped target. Every other platform, including
/// Linux and macOS used for development and `flutter test`, presents desktop
/// chrome.
TfPlatformKind platformKindFor(TargetPlatform platform) => switch (platform) {
      TargetPlatform.android => TfPlatformKind.android,
      _ => TfPlatformKind.desktop,
    };

/// The platform kind of this run. Override in tests to pick a shell.
@Riverpod(keepAlive: true)
TfPlatformKind platformKind(Ref ref) => platformKindFor(defaultTargetPlatform);
