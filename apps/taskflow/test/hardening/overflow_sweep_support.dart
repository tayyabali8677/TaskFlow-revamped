/// The route-driven overflow sweep (P9-T06): every reachable route is mounted
/// in the real router and shell, in a language, at a text scale and a window
/// width, and any `RenderFlex overflowed` or other framework error raised while
/// it lays out fails the case with the route and the offending widget.
///
/// The route list is [sweepRoutes]; `overflow_sweep_test.dart` proves it covers
/// every path constant of `app_routes.dart` and `app_router.dart`. The matrix
/// is [fastCases] (the merge gate) and [fullCases] (tag `sweep`, see
/// `docs/i18n/truncations.md` for how to run it).
library;

import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/notes_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/tasks/task_list_state.dart';
import 'package:taskflow/src/features/tasks/view_mode.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart' show TfPalette;

import '../features/finance/finance_harness.dart';
import '../support/pseudo_l10n.dart';
import '../support/pump_app.dart';
import '../support/seed.dart';

/// A language the sweep mounts.
class SweepLocale {
  const SweepLocale(this.name, this.locale, {this.pseudo});

  final String name;
  final Locale locale;

  /// Set for the pseudo-locales, which are served by [PseudoDelegate].
  final PseudoKind? pseudo;

  @override
  String toString() => name;
}

/// Simplified Chinese, as `locale_support.dart` declares it.
const chineseSimplifiedLocale =
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans');

const sweepEn = SweepLocale('en', Locale('en'));
const sweepEs = SweepLocale('es', Locale('es'));
const sweepAr = SweepLocale('ar', Locale('ar'));
const sweepUr = SweepLocale('ur', Locale('ur'));
const sweepZh = SweepLocale('zh', chineseSimplifiedLocale);
const sweepEnXa =
    SweepLocale('en-XA', Locale('en'), pseudo: PseudoKind.accented);
const sweepArXb = SweepLocale('ar-XB', Locale('ar'), pseudo: PseudoKind.rtl);

const allSweepLocales = [
  sweepEn,
  sweepEs,
  sweepAr,
  sweepUr,
  sweepZh,
  sweepEnXa,
  sweepArXb,
];

const compactWidth = Size(360, 740);
const largeWidth = Size(1280, 800);
const sweepScales = [1.0, 1.5, 2.0];

/// One mount of the matrix: a language, a scale and a window.
class SweepCase {
  const SweepCase(this.locale, this.scale, this.size);

  final SweepLocale locale;
  final double scale;
  final Size size;

  bool get compact => size.width < 600;

  String get name => '${locale.name} at ${size.width.round()} px, '
      '${scale}x text';
}

/// Every cell of the matrix: 7 languages, 3 scales, 2 widths.
final List<SweepCase> fullCases = [
  for (final l in allSweepLocales)
    for (final s in sweepScales)
      for (final size in [compactWidth, largeWidth]) SweepCase(l, s, size),
];

/// What the merge gate runs: the worst cases of each kind. English at 2x is
/// the largest scale; Spanish is the longest real language; en-XA is +40%; the
/// RTL pseudo-locale and Urdu mirror the layout (Arabic runs in the full row). Chinese has
/// no case of its own (it is the shortest language); its row runs under the
/// `sweep` tag.
final List<SweepCase> fastCases = [
  const SweepCase(sweepEn, 2.0, compactWidth),
  const SweepCase(sweepEs, 1.5, compactWidth),
  const SweepCase(sweepEs, 1.0, largeWidth),
  const SweepCase(sweepEnXa, 2.0, compactWidth),
  const SweepCase(sweepArXb, 1.5, compactWidth),
  const SweepCase(sweepUr, 1.5, largeWidth),
];

/// The ids the seed writes, for the detail routes.
class SweepIds {
  String task = 'x';
  String project = 'x';
  String area = 'x';
  String habit = 'x';
  String note = 'x';
  String debt = 'x';
}

/// One route of the sweep.
class SweepRoute {
  const SweepRoute(this.name, this.path, {this.before});

  final String name;

  /// The location, built from the seeded ids.
  final String Function(SweepIds ids) path;

  /// Runs before navigating (switch the Tasks view mode, for example).
  final void Function(ProviderContainer c)? before;
}

SweepRoute _r(String name, String path) => SweepRoute(name, (_) => path);

SweepRoute _tasksMode(TasksViewMode mode) => SweepRoute(
      'tasks ${mode.name}',
      (_) => '/tasks',
      before: (c) => c.read(taskListPrefsProvider.notifier).setMode(mode),
    );

/// Every reachable location: one per screen, plus the sub-views that change
/// the layout (the Tasks modes, the Calendar views, the progression tabs).
final List<SweepRoute> sweepRoutes = [
  _r('today', '/today'),
  _r('inbox', '/inbox'),
  _tasksMode(TasksViewMode.list),
  _tasksMode(TasksViewMode.board),
  _tasksMode(TasksViewMode.table),
  _tasksMode(TasksViewMode.gallery),
  _tasksMode(TasksViewMode.files),
  _tasksMode(TasksViewMode.timeline),
  _tasksMode(TasksViewMode.mindmap),
  SweepRoute('task detail', (i) => '/tasks/${i.task}'),
  _r('projects', '/projects'),
  SweepRoute('project detail', (i) => '/projects/${i.project}'),
  _r('areas', '/areas'),
  SweepRoute('area detail', (i) => '/areas/${i.area}'),
  _r('tags', '/tags'),
  _r('recurrence', '/recurrence'),
  _r('eisenhower', '/eisenhower'),
  _r('logbook', '/logbook'),
  _r('schedule', '/schedule'),
  _r('sprints', '/sprints'),
  _r('student', '/student'),
  _r('milestones', '/milestones'),
  _r('roadmap', '/roadmap'),
  _r('dependencies', '/dependencies'),
  _r('templates tasks', '/templates?kind=task'),
  _r('templates projects', '/templates?kind=project'),
  _r('calendar week', '/calendar?view=week'),
  _r('calendar month', '/calendar?view=month'),
  _r('year heatmap', '/calendar/heatmap'),
  _r('plan', '/plan'),
  _r('energy zones', '/plan/energy'),
  _r('habits', '/habits'),
  SweepRoute('habit detail', (i) => '/habits/${i.habit}'),
  _r('routine', '/routine'),
  _r('goals', '/goals'),
  _r('wellness', '/wellness'),
  _r('mood', '/wellness/mood'),
  _r('sleep', '/wellness/sleep'),
  _r('gratitude', '/wellness/gratitude'),
  _r('water and steps', '/wellness/water'),
  _r('wellbeing report', '/wellness/report'),
  _r('progression character', '/rpg'),
  _r('progression cards', '/rpg/collection'),
  _r('progression program', '/rpg/program'),
  _r('progression achievements', '/rpg/achievements'),
  _r('progression seasons', '/rpg/seasons'),
  _r('progression records', '/rpg/records'),
  _r('focus', '/focus'),
  _r('focus history', '/focus/history'),
  _r('focus sound', '/focus/sound'),
  _r('focus blocker', '/focus/blocker'),
  _r('ritual morning', '/ritual?kind=morning'),
  _r('ritual evening', '/ritual?kind=evening'),
  _r('ritual weekly', '/ritual?kind=weekly'),
  _r('weekly review', '/weekly-review'),
  _r('search', '/search?q=Plan'),
  _r('notes', '/notes'),
  SweepRoute('note editor', (i) => '/notes/${i.note}'),
  _r('reading', '/reading'),
  _r('daily note', '/daily'),
  _r('knowledge graph', '/knowledge-graph'),
  _r('whiteboard', '/whiteboard'),
  _r('finance', '/finance'),
  _r('transactions', '/finance/transactions'),
  _r('accounts', '/finance/accounts'),
  _r('transfers', '/finance/transfers'),
  _r('budgets', '/finance/budgets'),
  _r('savings goals', '/finance/goals'),
  _r('debts', '/finance/debts'),
  SweepRoute('debt detail', (i) => '/finance/debts/${i.debt}'),
  _r('receipts', '/finance/receipts'),
  _r('statements', '/finance/statements'),
  _r('finance trends', '/finance/analytics'),
  _r('analytics', '/analytics'),
  _r('activity', '/activity'),
  _r('automations', '/automations'),
  _r('rule builder', '/automations/rule/new'),
  _r('settings', '/settings'),
  _r('appearance', '/settings/appearance'),
  _r('database health', '/settings/database-health'),
  _r('about', '/settings/about'),
  _r('help', '/settings/help'),
  _r('voice input', '/settings/voice'),
  _r('data and backup', '/settings/data-backup'),
  _r('export', '/settings/export'),
  _r('custom fields', '/settings/custom-fields'),
  _r('people', '/settings/people'),
  _r('categories', '/settings/categories'),
  _r('modules', '/settings/modules'),
  _r('sync', '/settings/sync'),
  _r('notification settings', '/settings/notifications'),
  _r('reminders', '/settings/reminders'),
  _r('notification check', '/settings/notification-check'),
  _r('onboarding', '/onboarding'),
];

/// Long data for the dense surfaces: a title that must wrap or cut, a tag
/// whose name is one long word.
const longTitle = 'A very long task title that has to wrap over several lines '
    'without pushing anything off the narrow screen';
const longWord = 'Supercalifragilisticexpialidocious-Reorganizacion';

/// Light seed data: the shared world, long titles and names, a subtask, a
/// repeating task, a habit, a note, two ledger rows and a debt.
Future<SweepIds> seedSweep(Seeder s) async {
  final ids = SweepIds();
  final w = await s.world();
  ids.task = w.tasks['today']!.id;
  ids.project = w.launch.id;
  ids.area = w.work.id;
  await s.subtask(w.tasks['today']!, 'Draft the long announcement sentence');
  await s.series('Water the plants every single morning');
  final longTag = await s.tag(longWord);
  final longProject = await s.project(
    'Reorganizacion de la fecha de vencimiento',
    area: w.work,
  );
  await s.task(
    longTitle,
    project: longProject,
    dueInDays: 0,
    priority: Priority.high,
    estimateMinutes: 135,
    tags: [w.urgent, w.errand, longTag],
  );
  final inbox = await s.task('Bandeja de entrada', estimateMinutes: 45);
  // Two overlapping blocks on the pinned day, for the calendar week and plan.
  final scheduling = s.container.read(schedulingRepositoryProvider);
  await scheduling.scheduleBlock(
    w.tasks['today']!.id,
    date: s.today,
    startMinute: 9 * 60,
    estimateMinutes: 60,
  );
  await scheduling.scheduleBlock(
    inbox.id,
    date: s.today,
    startMinute: 9 * 60 + 30,
    estimateMinutes: 90,
  );
  await s.task(longTitle, dueInDays: -2, pinned: true);
  final habit = await s.container
      .read(habitRepositoryProvider)
      .create(name: 'Stretch for ten minutes', startDate: s.day(-10));
  ids.habit = habit.id;
  final note =
      await s.container.read(noteRepositoryProvider).create(title: longTitle);
  ids.note = note.id;
  final fin = FinanceSeed(s.container);
  final account =
      await fin.account('Everyday spending account', opening: 500000);
  final category = await fin.category('Groceries and household supplies');
  await fin.expense(account, 12050,
      description: longTitle, category: category, daysAgo: 1);
  await fin.income(account, 250000, description: 'Salary');
  final debt = await s.container.read(debtRepositoryProvider).create(
        direction: DebtDirection.lent,
        original: const Money(100000, Currency.pkr),
        date: s.day(-5),
        person: 'Ahmed',
        description: 'Lent for the long journey',
      );
  ids.debt = debt.id;
  return ids;
}

final List<String> _errors = [];
String _current = '';

void _capture(FlutterErrorDetails details) {
  final text = details.toString();
  if (Platform.environment['SWEEP_VERBOSE'] != null) {
    // ignore: avoid_print
    print('--- $_current\n$text');
  }
  final first = details.exceptionAsString().split('\n').first;
  final widget = RegExp(r'error-causing widget was:\s*\n\s*(.*\n.*)')
      .firstMatch(text)
      ?.group(1)
      ?.replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll('file:///home/user/TaskFlow-revamped/.claude/worktrees/', '');
  final creator = RegExp(r'creator: ([^\n]*)').firstMatch(text)?.group(1);
  final chain =
      creator == null ? '' : ' [${creator.split(' ← ').take(7).join(' < ')}]';
  final line = '$_current: $first${widget == null ? '' : ' at $widget'}$chain';
  if (!_errors.contains(line)) _errors.add(line);
}

/// Mounts the app once for [c] and visits every route of [routes]; returns one
/// line per distinct framework error (an overflow names its route and widget).
Future<List<String>> runSweep(
  WidgetTester tester,
  SweepCase c, {
  List<SweepRoute>? routes,
  bool empty = false,
  TfPalette? palette,
}) async {
  PackageInfo.setMockInitialValues(
    appName: 'TaskFlow',
    packageName: 'app.taskflow',
    version: '0.1.0',
    buildNumber: '1',
    buildSignature: '',
  );
  _errors.clear();
  _current = 'mount';
  final previous = FlutterError.onError;
  FlutterError.onError = _capture;
  addTearDown(() => FlutterError.onError = previous);

  final ids = SweepIds();
  final router = buildAppRouter(initialLocation: '/today');
  addTearDown(router.dispose);
  final app = await pumpApp(
    tester,
    router: router,
    platform: c.compact ? TfPlatformKind.android : TfPlatformKind.desktop,
    size: c.size,
    textScale: c.scale,
    locale: c.locale.locale,
    delegates:
        c.locale.pseudo == null ? null : pseudoDelegates(c.locale.pseudo!),
    palette: palette,
    overrides: [
      fileStoreProvider.overrideWith((ref) async => MemoryFileStore()),
    ],
    seed: empty
        ? null
        : (s) async {
            final seeded = await seedSweep(s);
            ids
              ..task = seeded.task
              ..project = seeded.project
              ..area = seeded.area
              ..habit = seeded.habit
              ..note = seeded.note
              ..debt = seeded.debt;
          },
  );
  Future<void> settle() async {
    await tester.pump();
    await app.settle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  await settle();
  for (final route in routes ?? sweepRoutes) {
    _current = route.name;
    if (Platform.environment['SWEEP_TRACE'] != null) {
      // ignore: avoid_print
      print('sweep: ${route.name}');
    }
    route.before?.call(app.container);
    router.go(route.path(ids));
    await settle();
  }
  _current = 'unmount';
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
  // Back to the test binding's handler before any expect() can fail.
  FlutterError.onError = previous;
  return List.of(_errors);
}
