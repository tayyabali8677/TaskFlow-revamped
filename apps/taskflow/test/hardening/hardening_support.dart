/// Shared by the P3 hardening tests (P3-T18): opening a screen in the real
/// route tree on a fixed Monday with time-shaped data, the semantics scan for
/// unnamed controls, and the keyboard walk.
///
/// The P1 hardening files keep private copies of the scan and the walk; the
/// P3 files share these.
library;

import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_domain/tf_domain.dart';

import '../features/focus/focus_harness.dart';
import '../support/seed.dart';

/// The narrow phone width of the hardening matrix.
const Size narrowPhone = Size(360, 740);

/// Monday 2 November 2026: the day `openFocus` pins the clock to.
final LocalDate hardeningToday = LocalDate(2026, 11, 2);

/// Time-shaped data on [hardeningToday]: a world of tasks, an overlapping
/// pair of blocks with long titles, a block outside the usual hours, a
/// repeating task and two finished focus sessions.
Future<void> seedTime(Seeder s) async {
  final w = await s.world();
  final scheduling = s.container.read(schedulingRepositoryProvider);
  await scheduling.scheduleBlock(
    w.tasks['today']!.id,
    date: hardeningToday,
    startMinute: 9 * 60,
    estimateMinutes: 60,
  );
  final long = await s.task(
    'A very long task title that has to wrap over several lines '
    'without pushing anything off the narrow screen',
    project: w.launch,
    dueInDays: 1,
    tags: [w.urgent, w.errand],
  );
  await scheduling.scheduleBlock(
    long.id,
    date: hardeningToday,
    startMinute: 9 * 60 + 30,
    estimateMinutes: 90,
  );
  final late = await s.task('Late evening review', dueInDays: 1);
  await scheduling.scheduleBlock(
    late.id,
    date: hardeningToday,
    startMinute: 23 * 60,
    estimateMinutes: 45,
  );
  // A task with a day and no time, for the plan's list and the all-day row.
  await s.task('Water the plants every single morning', dueInDays: 1);
  await s.series('Stretch for ten minutes every day');
  final sessions = s.container.read(focusSessionRepositoryProvider);
  for (final hour in [7, 8]) {
    final start = DateTime(
      hardeningToday.year,
      hardeningToday.month,
      hardeningToday.day,
      hour,
    ).millisecondsSinceEpoch;
    await sessions.append(
      FocusRecord(
        id: FocusRecord.idFor(start, w.tasks['today']!.id, FocusPhase.work),
        kind: FocusPhase.work,
        taskId: w.tasks['today']!.id,
        taskTitle: 'Write release notes',
        startedAtMs: start,
        endedAtMs: start + 1500 * 1000,
        plannedSeconds: 1500,
        actualSeconds: 1500,
        completed: true,
        localDate: hardeningToday,
      ),
    );
  }
}

/// Mounts the real app at [location] and returns the focus environment (it
/// owns the clock, the fake scheduler and the fake foreground service).
///
/// With [running] a focus session is started once the app is up, so the mini
/// bar and the running hub are on screen.
Future<FocusEnv> openScreen(
  WidgetTester tester,
  String location, {
  TfPlatformKind platform = TfPlatformKind.android,
  Brightness brightness = Brightness.light,
  double textScale = 2,
  Size size = narrowPhone,
  bool withData = true,
  bool running = false,
  List<Override> overrides = const [],

  /// Per-device preferences written before the app starts (for example
  /// `view.tasks.mode` to open the Tasks screen as a board).
  Map<String, String> preferences = const {},
}) async {
  final router = buildAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  final e = await openFocus(
    tester,
    router: router,
    platform: platform,
    brightness: brightness,
    textScale: textScale,
    size: size,
    overrides: overrides,
    seed: !withData && preferences.isEmpty
        ? null
        : (s) async {
            if (withData) await seedTime(s);
            final store =
                await s.container.read(preferenceStoreProvider.future);
            for (final entry in preferences.entries) {
              await store.set(entry.key, entry.value);
            }
          },
  );
  if (running) {
    final done = e.controller.start(
      taskId: 'hardening-task',
      taskTitle: 'Write the very long release announcement for everyone',
    );
    await e.settle();
    await done;
  }
  await settleScreen(tester, e);
  return e;
}

/// Lets streams deliver and animations finish, without `pumpAndSettle`'s
/// open-ended wait (a running timer keeps scheduling work).
Future<void> settleScreen(WidgetTester tester, FocusEnv e) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump();
    await e.h.settle();
  }
  await tester.pump(const Duration(milliseconds: 400));
  await e.h.settle();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Opens quick capture from the shell (the add button on Android, "New" on
/// desktop) and types a phrase that produces every kind of parse chip.
Future<void> openCaptureWithChips(
  WidgetTester tester,
  FocusEnv e,
  TfPlatformKind platform,
) async {
  if (platform == TfPlatformKind.android) {
    await tester.tap(find.byKey(const ValueKey('shell-fab')));
  } else {
    await tester.tap(find.text('New'));
  }
  await settleScreen(tester, e);
  await tester.enterText(
    find.byKey(const ValueKey('capture-title')),
    'Pay the electricity bill tomorrow at 5pm p1 for 30m #Home @urgent '
    'every week',
  );
  await settleScreen(tester, e);
}

/// Unmounts the tree and lets debounce and toast timers run out.
Future<void> closeScreen(WidgetTester tester, FocusEnv e) async {
  await e.dispose();
  await tester.pump(const Duration(seconds: 12));
}

// ── semantics ─────────────────────────────────────────────────────────────

bool _hasName(SemanticsData d) =>
    d.label.trim().isNotEmpty ||
    d.value.trim().isNotEmpty ||
    d.hint.trim().isNotEmpty ||
    d.tooltip.trim().isNotEmpty;

/// True when [node] or anything below it is named.
bool namedBelow(SemanticsNode node) {
  var found = _hasName(node.getSemanticsData());
  node.visitChildren((child) {
    if (namedBelow(child)) found = true;
    return !found;
  });
  return found;
}

/// Interactive nodes under [node] that no screen reader could name: no label,
/// value or hint on the node, on an ancestor, or on a descendant. Flutter
/// splits one control into a labelled node and a bare tap target, which is
/// fine; a bare tap target on its own is not.
List<String> namelessControls(
  SemanticsNode node,
  String path, {
  bool ancestorNamed = false,
}) {
  final out = <String>[];
  final data = node.getSemanticsData();
  final interactive = data.hasAction(SemanticsAction.tap) ||
      data.hasAction(SemanticsAction.setText) ||
      data.flagsCollection.isButton ||
      data.flagsCollection.isTextField ||
      data.flagsCollection.isChecked != CheckedState.none ||
      data.flagsCollection.isToggled != Tristate.none;
  final hidden = data.flagsCollection.isHidden;
  final named = _hasName(data);
  if (interactive &&
      !hidden &&
      !named &&
      !ancestorNamed &&
      !namedBelow(node) &&
      !node.isMergedIntoParent) {
    out.add('$path > #${node.id} ${node.rect} actions=${data.actions}');
  }
  node.visitChildren((child) {
    out.addAll(namelessControls(
      child,
      '$path/${data.label.split('\n').first}',
      ancestorNamed: ancestorNamed || named,
    ));
    return true;
  });
  return out;
}

/// Fails when the current screen has an unnamed control, or no semantics.
void expectNoNamelessControls(WidgetTester tester, String what) {
  final root = tester
      .binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!;
  expect(namedBelow(root), isTrue, reason: '$what: semantics tree is empty');
  final bad = namelessControls(root, '');
  expect(bad, isEmpty,
      reason: '$what has nameless controls:\n${bad.join('\n')}');
}

// ── keyboard ──────────────────────────────────────────────────────────────

/// One stop of a keyboard walk.
typedef TabStop = ({Rect rect, String what});

/// Tabs through the page and returns the focused widget's rect at each stop.
/// Stops when a stop repeats (the cycle closed; the repeat is not included)
/// or after [limit] presses. Fails if Tab ever lands on the empty toast
/// region.
Future<List<TabStop>> tabWalk(WidgetTester tester, {int limit = 80}) async {
  final stops = <TabStop>[];
  final seen = <FocusNode>{};
  for (var i = 0; i < limit; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final focus = FocusManager.instance.primaryFocus;
    final ctx = focus?.context;
    if (focus == null || ctx == null) continue;
    // The empty toast region must never be a Tab stop: Tab cannot leave it,
    // so the last stop of the page would be a keyboard trap.
    if (focus.debugLabel == 'TfToasts') {
      fail('Tab reached the empty toast region after ${stops.length} stops '
          '(a keyboard trap)');
    }
    final box = ctx.findRenderObject();
    if (box is! RenderBox || !box.attached) continue;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (!seen.add(focus)) break;
    stops.add((rect: rect, what: _describe(ctx)));
  }
  return stops;
}

/// The first text under (or the semantic label of) a focused element, for
/// failure messages.
String _describe(BuildContext ctx) {
  String? text;
  void visit(Element e) {
    if (text != null) return;
    final w = e.widget;
    if (w is Text && (w.data ?? '').isNotEmpty) {
      text = w.data;
      return;
    }
    if (w is Semantics && (w.properties.label ?? '').isNotEmpty) {
      text = w.properties.label;
      return;
    }
    e.visitChildren(visit);
  }

  (ctx as Element).visitChildren(visit);
  return '${ctx.widget.runtimeType} "${text ?? ''}"';
}
