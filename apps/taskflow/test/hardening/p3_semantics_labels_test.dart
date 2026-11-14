/// P3-T18: nothing a screen reader can activate or type into is nameless on
/// the P3 screens. Mounts each in the real route tree with semantics on, walks
/// the semantics tree and fails on any node that can be tapped, toggled or
/// typed into but has no label, value or hint (see
/// `semantics_labels_test.dart` for the P1 screens and the reasoning).
///
/// Beyond the plain routes: the tasks board and table, quick capture with its
/// parse chips, a running focus session (hub and mini bar), and the focus
/// settings sheet.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';

import '../features/focus/focus_harness.dart';
import '../features/tasks/tasks_mode_support.dart';
import 'hardening_support.dart';

Size _sizeOf(TfPlatformKind platform) => platform == TfPlatformKind.android
    ? const Size(412, 915)
    : const Size(1280, 800);

/// A Tasks view mode: through the overflow menu on a phone, the segmented
/// control elsewhere.
Future<void> _chooseMode(WidgetTester tester, FocusEnv e, String label) async {
  await chooseTasksMode(tester, label);
  await settleScreen(tester, e);
}

Future<void> _tapText(WidgetTester tester, FocusEnv e, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pump();
  await tester.tap(find.text(text));
  await settleScreen(tester, e);
}

class _Case {
  const _Case(this.name, this.location, {this.running = false, this.after});

  final String name;
  final String location;
  final bool running;
  final Future<void> Function(
    WidgetTester tester,
    FocusEnv e,
    TfPlatformKind platform,
  )? after;
}

final _cases = <_Case>[
  const _Case('calendar week', '/calendar?view=week'),
  const _Case('calendar month', '/calendar?view=month'),
  const _Case('daily plan', '/plan?date=2026-11-02'),
  const _Case('energy zones', '/plan/energy'),
  _Case('tasks board', '/tasks',
      after: (t, e, p) => _chooseMode(t, e, 'Board')),
  _Case('tasks table', '/tasks',
      after: (t, e, p) => _chooseMode(t, e, 'Table')),
  const _Case('quick capture chips', '/tasks', after: openCaptureWithChips),
  const _Case('focus hub idle', '/focus'),
  const _Case('focus hub running', '/focus', running: true),
  const _Case('focus history', '/focus/history'),
  const _Case('mini bar over tasks', '/tasks', running: true),
  _Case(
    'focus settings sheet',
    '/focus',
    after: (t, e, p) => _tapText(t, e, 'Timer settings'),
  ),
];

void main() {
  for (final platform in TfPlatformKind.values) {
    for (final c in _cases) {
      testWidgets('${c.name} has no nameless controls (${platform.name})',
          (tester) async {
        final handle = tester.ensureSemantics();
        final e = await openScreen(
          tester,
          c.location,
          platform: platform,
          size: _sizeOf(platform),
          textScale: 1,
          running: c.running,
        );
        if (c.after != null) await c.after!(tester, e, platform);
        expect(tester.takeException(), isNull);
        expectNoNamelessControls(tester, '${c.name} (${platform.name})');
        await closeScreen(tester, e);
        handle.dispose();
      });
    }
  }

  testWidgets('empty time screens have no nameless controls', (tester) async {
    final handle = tester.ensureSemantics();
    for (final location in [
      '/calendar?view=week',
      '/calendar?view=month',
      '/plan?date=2026-11-02',
      '/focus/history',
    ]) {
      final e = await openScreen(
        tester,
        location,
        platform: TfPlatformKind.desktop,
        size: _sizeOf(TfPlatformKind.desktop),
        textScale: 1,
        withData: false,
      );
      expectNoNamelessControls(tester, '$location (empty)');
      await closeScreen(tester, e);
    }
    handle.dispose();
  });

  testWidgets('the scan can fail: a bare tap target is reported',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: GestureDetector(
            onTap: () {},
            child: const SizedBox.square(dimension: 48),
          ),
        ),
      ),
    );
    final root = tester
        .binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!;
    expect(namelessControls(root, ''), isNotEmpty);
    handle.dispose();
  });
}
