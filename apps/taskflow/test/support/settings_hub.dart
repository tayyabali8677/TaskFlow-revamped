/// Reaching rows of the Settings hub in tests. The hub is a long lazy list
/// and, since P16-K5, keeps its rarely used rows under "More settings",
/// closed until opened.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/settings/settings_screen.dart';

/// The hub's own list (the shell and the search field have scrollables too).
final Finder settingsHubList = find
    .descendant(
      of: find.byType(SettingsScreen),
      matching: find.byType(Scrollable),
    )
    .first;

/// Scrolls the hub until [finder] is built, then fully on screen.
Future<void> revealInSettingsHub(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 120, scrollable: settingsHubList);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

/// Opens "More settings" (P16-K5).
Future<void> openMoreSettings(WidgetTester tester) async {
  final more = find.byKey(const ValueKey('settings-more'));
  await revealInSettingsHub(tester, more);
  await tester.tap(more);
  await tester.pumpAndSettle();
}
