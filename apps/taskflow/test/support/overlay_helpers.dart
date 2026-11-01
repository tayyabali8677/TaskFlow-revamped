/// Widget-test helpers for overlays: toasts, dialogs, sheets and the back
/// button. They drive the app the way a user does (tap, Escape, hardware
/// back) so a test fails when the overlay is not reachable that way.
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps until animations and timers started by a gesture have finished.
Future<void> settleOverlays(WidgetTester tester) => tester.pumpAndSettle();

/// Taps the control labelled [label] and lets the overlay animate.
Future<void> tapLabel(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// The Android hardware back button (or the gesture). Dismisses the topmost
/// overlay first, then navigates, as 03 section 1 requires.
Future<void> pressBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// The Escape key.
Future<void> pressEscape(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pumpAndSettle();
}

/// Expects a toast showing [message] (and, if given, an action button
/// labelled [action]).
void expectToast(String message, {String? action}) {
  expect(find.text(message), findsOneWidget, reason: 'toast "$message"');
  if (action != null) {
    expect(find.text(action), findsOneWidget, reason: 'action "$action"');
  }
}

void expectNoToast(String message) {
  expect(find.text(message), findsNothing, reason: 'toast "$message"');
}

/// Taps the action button of the toast ("Undo").
Future<void> tapToastAction(WidgetTester tester, String action) =>
    tapLabel(tester, action);

/// Lets every toast's timer run out (the longest default is 8 seconds).
Future<void> letToastsExpire(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 10));
  await tester.pumpAndSettle();
}
