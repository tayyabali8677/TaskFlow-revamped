/// P3-T18: every P3 screen at 360 px wide and 2x text scale, in the real route
/// tree with the real shell, on both platform kinds, in light and dark. A
/// RenderFlex overflow or any thrown build error fails the test (the framework
/// reports overflow as an exception, which `takeException` returns).
///
/// Screens: calendar week and month, daily plan, energy zones, tasks board and
/// table, quick capture with its parse chips, focus hub (idle and running),
/// focus history, and the focus mini bar over another screen.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:tf_ui/tf_ui.dart';

import '../features/focus/focus_harness.dart';
import 'hardening_support.dart';

/// One screen of the matrix: where to open it and what to do once it is up.
class _Screen {
  const _Screen(
    this.name,
    this.location, {
    this.running = false,
    this.after,
    this.expectFinder,
  });

  final String name;
  final String location;
  final bool running;

  /// Further steps (switch the tasks view, open an overlay).
  final Future<void> Function(
    WidgetTester tester,
    FocusEnv e,
    TfPlatformKind platform,
  )? after;

  /// Something that must be on screen, so a blank page cannot pass.
  final Finder Function()? expectFinder;
}

Future<void> _tapSegment(WidgetTester tester, FocusEnv e, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pump();
  await tester.tap(find.text(label));
  await settleScreen(tester, e);
}

final _screens = <_Screen>[
  _Screen('calendar week', '/calendar?view=week',
      expectFinder: () => find.textContaining('Write release notes')),
  const _Screen('calendar month', '/calendar?view=month'),
  const _Screen('daily plan', '/plan?date=2026-11-02'),
  const _Screen('energy zones', '/plan/energy'),
  _Screen('tasks board', '/tasks',
      after: (t, e, p) => _tapSegment(t, e, 'Board'),
      expectFinder: () => find.byType(TfKanbanBoard)),
  _Screen('tasks table', '/tasks',
      after: (t, e, p) => _tapSegment(t, e, 'Table')),
  _Screen('quick capture chips', '/tasks',
      after: openCaptureWithChips,
      expectFinder: () => find.byType(TfParsedTokenChip)),
  const _Screen('focus hub idle', '/focus'),
  const _Screen('focus hub running', '/focus', running: true),
  const _Screen('focus history', '/focus/history'),
  _Screen('mini bar over tasks', '/tasks',
      running: true, expectFinder: () => find.text('Focus')),
];

void main() {
  for (final platform in TfPlatformKind.values) {
    for (final brightness in Brightness.values) {
      for (final screen in _screens) {
        testWidgets(
            '${screen.name} at 360 px, 2x text '
            '(${platform.name}, ${brightness.name})', (tester) async {
          final e = await openScreen(
            tester,
            screen.location,
            platform: platform,
            brightness: brightness,
            running: screen.running,
          );
          expect(tester.takeException(), isNull, reason: 'on open');
          if (screen.after != null) {
            await screen.after!(tester, e, platform);
            expect(tester.takeException(), isNull, reason: 'after the steps');
          }
          if (screen.expectFinder != null) {
            expect(screen.expectFinder!(), findsWidgets,
                reason: '${screen.name} shows nothing recognisable');
          }
          await closeScreen(tester, e);
        });
      }
    }
  }

  // Empty data: the empty states of the time screens at the same size.
  for (final platform in TfPlatformKind.values) {
    for (final location in [
      '/calendar?view=week',
      '/calendar?view=month',
      '/plan?date=2026-11-02',
      '/focus/history',
      '/focus',
    ]) {
      testWidgets('$location with no data (${platform.name})', (tester) async {
        final e = await openScreen(
          tester,
          location,
          platform: platform,
          withData: false,
        );
        expect(tester.takeException(), isNull);
        await closeScreen(tester, e);
      });
    }
  }

  // The kinds of width the matrix does not otherwise reach: the table as a
  // real table at its smallest width, at 2x text.
  for (final platform in TfPlatformKind.values) {
    testWidgets('tasks table at 1024 px, 2x text (${platform.name})',
        (tester) async {
      final e = await openScreen(
        tester,
        '/tasks',
        platform: platform,
        size: const Size(1024, 800),
      );
      await _tapSegment(tester, e, 'Table');
      expect(tester.takeException(), isNull);
      await closeScreen(tester, e);
    });
  }
}
