/// A [BlockerPlatform] that records what it was asked and blocks nothing, for
/// tests (a headless run has nothing to enforce against).
library;

import 'package:tf_domain/tf_domain.dart';

import 'blocker_platform.dart';

final class FakeBlockerPlatform implements BlockerPlatform {
  FakeBlockerPlatform({
    this.caps = const BlockerCapabilities(
      appBlocking: true,
      strictMode: true,
      reason: BlockerReason.ready,
    ),
  });

  /// What [capabilities] answers; change it between calls to simulate a
  /// permission being granted.
  BlockerCapabilities caps;

  /// Every call, oldest first: `start 2`, `override 5m`, `override none`,
  /// `stop`, `open usageAccess`.
  final List<String> calls = [];

  /// Whether enforcement is running in the fake.
  bool running = false;

  /// What [openPermissionSettings] answers.
  bool canOpenSettings = true;

  /// When true, [startEnforcing] throws.
  bool failStart = false;

  /// The list the fake was last asked to enforce.
  Blocklist? enforced;

  @override
  Future<BlockerCapabilities> capabilities() async => caps;

  @override
  Future<bool> openPermissionSettings(BlockerPermission permission) async {
    calls.add('open ${permission.key}');
    return canOpenSettings;
  }

  @override
  Future<bool> startEnforcing(Blocklist list) async {
    calls.add('start ${list.items.length}');
    if (failStart) throw StateError('start failed');
    enforced = list;
    running = true;
    return true;
  }

  @override
  Future<void> setOverride(BlockerOverride? override) async {
    calls.add('override ${override?.choice.key ?? 'none'}');
  }

  @override
  Future<void> stopEnforcing() async {
    calls.add('stop');
    running = false;
  }
}
