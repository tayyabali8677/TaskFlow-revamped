import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Picks a Tasks view mode by its label. On a phone the modes live in the
/// overflow menu beside the title; on a computer they are a segmented control
/// (which scrolls sideways at large text).
Future<void> chooseTasksMode(WidgetTester t, String label) async {
  final more = find.byKey(const ValueKey('tasks-more'));
  if (more.evaluate().isNotEmpty) {
    await t.tap(more);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
  } else {
    await t.ensureVisible(find.text(label));
    await t.pump();
  }
  await t.tap(find.text(label));
}
