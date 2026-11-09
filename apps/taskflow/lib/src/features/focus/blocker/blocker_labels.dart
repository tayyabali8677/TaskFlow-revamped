/// Words for the distraction blocker, derived from [BlockerCapabilities] and
/// the state so a sentence can never promise more than the build can do.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../../l10n/l10n.dart';
import 'blocker_controller.dart';

/// What the build can block, in one sentence.
String capabilitiesLine(AppLocalizations l10n, BlockerCapabilities caps) {
  if (caps.appBlocking && caps.websiteBlocking) return l10n.blockerCapBoth;
  if (caps.appBlocking) return l10n.blockerCapAppsOnly;
  if (caps.websiteBlocking) return l10n.blockerCapSitesOnly;
  return l10n.blockerCapNone;
}

String permissionName(AppLocalizations l10n, BlockerPermission p) =>
    switch (p) {
      BlockerPermission.usageAccess => l10n.blockerPermUsageAccess,
      BlockerPermission.accessibility => l10n.blockerPermAccessibility,
      BlockerPermission.drawOverApps => l10n.blockerPermDrawOverApps,
    };

String permissionWhy(AppLocalizations l10n, BlockerPermission p) => switch (p) {
      BlockerPermission.usageAccess => l10n.blockerPermUsageAccessWhy,
      BlockerPermission.accessibility => l10n.blockerPermAccessibilityWhy,
      BlockerPermission.drawOverApps => l10n.blockerPermDrawOverAppsWhy,
    };

String choiceName(AppLocalizations l10n, OverrideChoice c) => switch (c) {
      OverrideChoice.fiveMinutes => l10n.blockerChoice5,
      OverrideChoice.fifteenMinutes => l10n.blockerChoice15,
      OverrideChoice.unlockOnce => l10n.blockerChoiceOnce,
    };

/// The status line. [time] formats a clock time for the paused case.
String statusLine(
  AppLocalizations l10n,
  BlockerState s, {
  required DateTime now,
  required String Function(DateTime) time,
}) {
  if (!s.caps.canEnforce) return l10n.blockerStatusUnavailable;
  if (!s.enabled) return l10n.blockerStatusOff;
  if (s.permissionsMissing) return l10n.blockerStatusNeedsPermission;
  if (!s.list.items.any((i) => i.enabled && i.mode == BlockMode.block)) {
    return l10n.blockerStatusNoItems;
  }
  if (!s.sessionActive) return l10n.blockerStatusWaiting;
  final o = s.override;
  if (o != null && o.isOpen(now)) {
    final end = o.endsAt;
    return end == null
        ? l10n.blockerStatusOnce
        : l10n.blockerStatusPaused(time(end));
  }
  return s.enforcing ? l10n.blockerStatusBlocking : l10n.blockerStatusWaiting;
}
