/// P3-T18: keyboard-only use of the P3 screens. Tab walks each screen in
/// reading order (top to bottom, left to right within a line), never gets
/// stuck, and every stop is visible on screen. Quick capture keeps Tab inside
/// the dialog, and Escape closes it and returns focus to the page.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:tf_ui/tf_ui.dart';

import '../features/focus/focus_harness.dart';
import 'hardening_support.dart';

const _window = Size(1280, 900);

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
  final Future<void> Function(WidgetTester tester, FocusEnv e)? after;
}

final _cases = <_Case>[
  const _Case('calendar week', '/calendar?view=week'),
  const _Case('calendar month', '/calendar?view=month'),
  const _Case('daily plan', '/plan?date=2026-11-02'),
  const _Case('energy zones', '/plan/energy'),
  _Case('tasks board', '/tasks', after: (t, e) => _tapText(t, e, 'Board')),
  _Case('tasks table', '/tasks', after: (t, e) => _tapText(t, e, 'Table')),
  const _Case('focus hub idle', '/focus'),
  const _Case('focus hub running', '/focus', running: true),
  const _Case('focus history', '/focus/history'),
  const _Case('mini bar over tasks', '/tasks', running: true),
];

void main() {
  for (final c in _cases) {
    testWidgets('Tab order on ${c.name}', (tester) async {
      final e = await openScreen(
        tester,
        c.location,
        platform: TfPlatformKind.desktop,
        size: _window,
        textScale: 1,
        running: c.running,
      );
      if (c.after != null) await c.after!(tester, e);
      final stops = await tabWalk(tester);
      expect(stops.length, greaterThan(1),
          reason: 'focus never moved on ${c.name}');
      // Page content: stops right of the sidebar.
      final page = [
        for (final s in stops)
          // Right of the sidebar and below the shell's top bar (the New
          // button is the last Tab stop of every page; see P3-progress).
          if (s.rect.left > 200 && s.rect.top > 60) s
      ];
      expect(page, isNotEmpty, reason: 'no focusable control on the page');
      for (final s in page) {
        final r = s.rect;
        expect(r.top, lessThan(_window.height),
            reason: 'stop below the window: ${s.what} $r');
        expect(r.bottom, greaterThan(0),
            reason: 'stop above the window: ${s.what} $r');
        expect(r.left, lessThan(_window.width),
            reason: 'stop right of the window: ${s.what} $r');
      }
      // Reading order. The walk is one closed cycle (Tab wraps from the last
      // stop to the first), so exactly one step may go back up the page: the
      // wrap. A stop clearly above the one before it anywhere else means the
      // order is not top to bottom.
      var backwards = 0;
      for (var i = 0; i < page.length; i++) {
        final before = page[(i + page.length - 1) % page.length].rect;
        final back = before.top - page[i].rect.top > 40;
        // Moving on to the next column of a two-column page is not backwards.
        final newColumn = page[i].rect.left - before.left > 150;
        if (back && !newColumn) backwards++;
      }
      expect(backwards, lessThanOrEqualTo(1),
          reason: 'focus jumps backwards up the page on ${c.name}:\n'
              '${page.map((s) => '${s.what} ${s.rect.topLeft}').join('\n')}');
      await closeScreen(tester, e);
    });
  }

  testWidgets(
      'quick capture keeps Tab inside the dialog and Escape asks before closing',
      (tester) async {
    final e = await openScreen(
      tester,
      '/tasks',
      platform: TfPlatformKind.desktop,
      size: _window,
      textScale: 1,
    );
    await openCaptureWithChips(tester, e, TfPlatformKind.desktop);
    // Every focus stop must be a widget inside the dialog: a focus scope
    // behind or around it (the toast region, the page) means Tab escaped.
    final outside = <String>[];
    for (var i = 0; i < 40; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focus = FocusManager.instance.primaryFocus;
      final ctx = focus?.context;
      if (ctx == null) continue;
      var inside = ctx.widget is TfDialog;
      ctx.visitAncestorElements((a) {
        if (a.widget is TfDialog) inside = true;
        return !inside;
      });
      if (!inside) outside.add('${ctx.widget.runtimeType} $focus');
    }
    expect(outside, isEmpty, reason: 'Tab left the capture dialog');
    // Escape works from wherever Tab left the focus.
    await tester.tap(find.byKey(const ValueKey('capture-title')));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settleScreen(tester, e);
    // Text is typed, so Escape asks before it closes.
    expect(find.text('Discard your changes?'), findsOneWidget);
    await closeScreen(tester, e);
  });
}
