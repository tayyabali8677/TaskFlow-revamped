/// Personal records and the yearly wrapped (S-76): insufficient history says
/// what is needed (no zeros), the record tiles, the year picker, the wrapped as
/// stacked cards on a desktop and pages on a phone, saving it as a PNG,
/// loading and error states, keyboard operation, and the layout at 360 px and
/// 2x text on both platforms.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/features/progression/history_providers.dart';
import 'package:taskflow/src/features/progression/progression_screen.dart';
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

final class _SavingGateway implements FileGateway {
  final saved = <({String name, Uint8List bytes, String mime})>[];
  bool fail = false;

  @override
  Future<PickedFile?> pickFile({
    required String dialogTitle,
    required int maxBytes,
  }) async =>
      null;

  @override
  Future<bool> saveFile({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    if (fail) throw StateError('disk full');
    saved.add((name: fileName, bytes: bytes, mime: mimeType));
    return true;
  }
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// [days] days of habit ticks in November 2026, a three-task day and focus.
/// One write per `h.write`.
Future<void> _seed(AppHarness h, {int days = 8, bool lastYear = false}) async {
  final habits = h.container.read(habitRepositoryProvider);
  final habit = await h.write(
    () => habits.create(name: 'Read', startDate: LocalDate(2026, 1, 1)),
  );
  for (var i = 0; i < days; i++) {
    await h.write(() => habits.complete(habit.id, LocalDate(2026, 11, 1 + i)));
  }
  if (lastYear) {
    await h.write(() => habits.complete(habit.id, LocalDate(2025, 12, 31)));
  }
  for (var i = 0; i < 3; i++) {
    final t = await h.write(() => h.tasks.create(title: 'Task $i'));
    await h.write(() => h.tasks.setStatus(t.id, TaskStatus.completed));
  }
  final sessions = h.container.read(focusSessionRepositoryProvider);
  await h.write(
    () => sessions.append(FocusRecord(
      id: 'f1',
      kind: FocusPhase.work,
      taskId: null,
      taskTitle: null,
      startedAtMs: 1000,
      endedAtMs: 1000 + 40 * 60000,
      plannedSeconds: 2400,
      actualSeconds: 2400,
      completed: true,
      localDate: LocalDate(2026, 11, 2),
    )),
  );
}

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
  List<Override> overrides = const [],
  int? seedDays,
  bool lastYear = false,
}) async {
  final h = await pumpApp(
    tester,
    home: const ProgressionScreen(tab: ProgressionTab.records),
    platform: platform,
    size: size,
    textScale: textScale,
    overrides: overrides,
  );
  if (seedDays != null) {
    await _seed(h, days: seedDays, lastYear: lastYear);
  }
  for (var i = 0; i < 4; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return h;
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('no history at all says what is needed and shows no zeros',
      (tester) async {
    await _open(tester);
    expect(find.byKey(const ValueKey('rrec-needs')), findsOneWidget);
    expect(
      find.text('Records appear after 7 days with completed tasks, focus '
          'sessions or habits. You have 0.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('rrec-wrapped-empty')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('three days of data is "not enough history"', (tester) async {
    await _open(tester, seedDays: 3);
    expect(find.byKey(const ValueKey('rrec-needs')), findsOneWidget);
    expect(find.textContaining('You have 3.'), findsWidgets);
    expect(find.byKey(const ValueKey('rrec-wrapped-needs')), findsOneWidget);
    expect(
      find.text('Your year in review needs at least 7 active days in 2026. '
          'You have 3.'),
      findsOneWidget,
    );
    await _unmount(tester);
  });

  testWidgets('with enough history the record tiles read in words',
      (tester) async {
    await _open(tester, seedDays: 8);
    expect(find.byKey(const ValueKey('rrec-needs')), findsNothing);
    expect(find.text('Most tasks in a day'), findsOneWidget);
    expect(find.text('Longest run of active days'), findsOneWidget);
    expect(find.text('8 days'), findsWidgets);
    expect(find.text('Most focus in a day'), findsOneWidget);
    expect(find.textContaining('40 min on'), findsWidgets);
    await _unmount(tester);
  });

  testWidgets('the wrapped tells the year as stacked cards', (tester) async {
    await _open(tester, seedDays: 8);
    expect(find.byKey(const ValueKey('rrec-story')), findsOneWidget);
    expect(find.text('Active days'), findsOneWidget);
    expect(find.textContaining('days in 2026'), findsOneWidget);
    expect(find.textContaining('minutes of focus'), findsOneWidget);
    expect(find.textContaining('habit ticks'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('another year has its own answer', (tester) async {
    await _open(tester, seedDays: 8, lastYear: true);
    await tester.tap(find.byKey(const ValueKey('rrec-year-2025')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rrec-story')), findsNothing);
    expect(find.textContaining('active days in 2025'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('saving the wrapped writes a PNG through the file gateway',
      (tester) async {
    final gateway = _SavingGateway();
    final h = await _open(
      tester,
      seedDays: 8,
      overrides: [fileGatewayProvider.overrideWithValue(gateway)],
    );
    await _reveal(tester, find.byKey(const ValueKey('rrec-save')));
    await tester.tap(find.byKey(const ValueKey('rrec-save')));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pumpAndSettle();
    await h.settle();
    expect(gateway.saved, hasLength(1));
    expect(gateway.saved.single.name, 'taskflow-2026.png');
    expect(gateway.saved.single.mime, 'image/png');
    expect(
        gateway.saved.single.bytes.take(4).toList(), [0x89, 0x50, 0x4E, 0x47]);
    await _unmount(tester);
  });

  testWidgets('a failed save says so', (tester) async {
    final gateway = _SavingGateway()..fail = true;
    final h = await _open(
      tester,
      seedDays: 8,
      overrides: [fileGatewayProvider.overrideWithValue(gateway)],
    );
    await _reveal(tester, find.byKey(const ValueKey('rrec-save')));
    await tester.tap(find.byKey(const ValueKey('rrec-save')));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pumpAndSettle();
    await h.settle();
    expect(find.text('The image could not be saved.'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('on a phone the wrapped is paged', (tester) async {
    await _open(
      tester,
      platform: TfPlatformKind.android,
      size: const Size(390, 844),
      seedDays: 8,
    );
    expect(find.byKey(const ValueKey('rrec-paged')), findsOneWidget);
    expect(find.text('Page 1 of 6'), findsOneWidget);
    await _reveal(tester, find.byKey(const ValueKey('rrec-next')));
    await tester.tap(find.byKey(const ValueKey('rrec-next')));
    await tester.pumpAndSettle();
    expect(find.text('Page 2 of 6'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('rrec-prev')));
    await tester.pumpAndSettle();
    expect(find.text('Page 1 of 6'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a failed read shows the error', (tester) async {
    await _open(tester, overrides: [
      historyBoardProvider.overrideWith((ref) => Stream.error('boom')),
    ]);
    expect(find.text('Your progress could not be loaded'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('loading shows a skeleton', (tester) async {
    final h = await pumpApp(
      tester,
      home: const ProgressionScreen(tab: ProgressionTab.records),
      overrides: [
        historyBoardProvider.overrideWith((ref) => const Stream.empty()),
      ],
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('Loading your progress'), findsWidgets);
    await h.dispose();
  });

  testWidgets('keyboard: the year chips are reachable and Enter selects',
      (tester) async {
    await _open(tester, seedDays: 8, lastYear: true);
    const key = ValueKey('rrec-year-2025');
    bool onIt() {
      final focused = FocusManager.instance.primaryFocus?.context;
      if (focused == null) return false;
      var found = focused.widget.key == key;
      focused.visitAncestorElements((e) {
        if (e.widget.key == key) found = true;
        return !found;
      });
      return found;
    }

    var guard = 0;
    while (!onIt() && guard++ < 60) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(onIt(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.textContaining('active days in 2025'), findsOneWidget);
    await _unmount(tester);
  });

  for (final platform in TfPlatformKind.values) {
    testWidgets('360 px wide at 2x text on ${platform.name}: no overflow',
        (tester) async {
      await _open(
        tester,
        platform: platform,
        size: const Size(360, 780),
        textScale: 2,
        seedDays: 8,
      );
      expect(tester.takeException(), isNull);
      await _unmount(tester);
    });
  }
}
