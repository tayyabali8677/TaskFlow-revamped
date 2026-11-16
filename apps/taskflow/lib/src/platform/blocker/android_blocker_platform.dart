/// App blocking on Android (S-50, P15-T11, decision D-14: usage access plus
/// a draw-over-apps notice, sideload only).
///
/// The Dart half of `BlockerChannel.kt`. While a focus session is being
/// blocked, the native side looks about once a second at which app is in
/// front (UsageStatsManager, needs usage access) and covers a blocked one
/// with a notice that has one button back to TaskFlow (needs "display over
/// other apps"). It runs inside the app's process, which the focus timer's
/// foreground service keeps alive during a session; if Android stops the
/// process, blocking stops with it. Websites are not blocked.
///
/// **Not verified on this machine:** the Kotlin side has not been built or
/// run (no device, no Android build here). The capability answer is
/// conservative: anything the channel cannot answer reads as "cannot block".
library;

import 'package:flutter/services.dart';
import 'package:tf_domain/tf_domain.dart';

import 'blocker_platform.dart';

final class AndroidBlockerPlatform implements BlockerPlatform {
  const AndroidBlockerPlatform({
    this.channel = const MethodChannel('taskflow/blocker'),
  });

  final MethodChannel channel;

  @override
  Future<BlockerCapabilities> capabilities() async {
    final Map<Object?, Object?>? answer;
    try {
      answer = await channel.invokeMapMethod<Object?, Object?>('capabilities');
    } on Object {
      return BlockerCapabilities.unavailable;
    }
    if (answer == null) return BlockerCapabilities.unavailable;
    final missing = [
      if (answer['usageAccess'] != true) BlockerPermission.usageAccess,
      if (answer['overlay'] != true) BlockerPermission.drawOverApps,
    ];
    return BlockerCapabilities(
      appBlocking: true,
      strictMode: true,
      needsPermission: missing,
      reason:
          missing.isEmpty ? BlockerReason.ready : BlockerReason.needsPermission,
    );
  }

  @override
  Future<bool> openPermissionSettings(BlockerPermission permission) async {
    try {
      return await channel.invokeMethod<bool>(
            'openSettings',
            {'permission': permission.key},
          ) ??
          false;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> startEnforcing(Blocklist list, {BlockScreenWords? words}) async {
    final apps = list.ofKind(BlockTarget.app).where((i) => i.enabled);
    return await channel.invokeMethod<bool>('start', {
          'block': [
            for (final i in apps)
              if (i.mode == BlockMode.block) i.pattern,
          ],
          'allow': [
            for (final i in apps)
              if (i.mode == BlockMode.allow) i.pattern,
          ],
          if (words != null) 'title': words.title,
          if (words != null) 'body': words.body,
          if (words != null) 'back': words.back,
        }) ??
        false;
  }

  @override
  Future<void> setOverride(BlockerOverride? override) =>
      channel.invokeMethod<void>('override', {
        if (override != null && override.endsAt != null)
          'until': override.endsAt!.millisecondsSinceEpoch,
        if (override != null && override.endsAt == null) 'once': true,
      });

  @override
  Future<void> stopEnforcing() async {
    try {
      await channel.invokeMethod<void>('stop');
    } on Object {
      // Nothing was running.
    }
  }

  @override
  Future<List<LaunchableApp>> launchableApps() async {
    final List<Object?>? rows;
    try {
      rows = await channel.invokeListMethod<Object?>('apps');
    } on Object {
      return const [];
    }
    final apps = <LaunchableApp>[
      for (final r in rows ?? const [])
        if (r is Map && r['package'] is String)
          LaunchableApp(
            r['package'] as String,
            (r['label'] as String?) ?? r['package'] as String,
          ),
    ];
    apps.sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    return apps;
  }
}
