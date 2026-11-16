/// The update check's outside world (P15-T09): where `version.json` lives,
/// the HTTPS client, and the installed version.
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. The default client never reaches the network; `main` installs the
/// real one, and tests use a fake.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../features/settings/about/updates/update_manifest.dart';
import '../platform/updates/update_feed_client.dart';

/// Decision D-12: the release file is published with every GitHub release
/// as an asset named `version.json`, so "latest" always names the newest.
/// A mirror reachable from China can replace this address.
final updateFeedUrlProvider = Provider<Uri>(
  (ref) => Uri.parse(
    'https://github.com/tayyabali8677/TaskFlow-revamped/releases/latest/download/version.json',
  ),
);

/// Who fetches it. Tests override with a fake; `main` with the real client.
final updateFeedClientProvider = Provider<UpdateFeedClient>(
  (ref) => const NoNetworkUpdateFeedClient(),
);

/// The version and build of this install; null when they cannot be read.
final installedVersionProvider = FutureProvider<AppVersion?>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return AppVersion.tryParse(
        info.version, int.tryParse(info.buildNumber) ?? 0);
  } on Object {
    return null;
  }
});
