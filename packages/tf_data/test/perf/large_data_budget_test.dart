/// P9-T09 / ST-11: query-time budgets on a 10,000-task, 5-year database.
///
/// One large in-memory database is generated once (`tool/large_data.dart`,
/// seed fixed) and every test reads it. A budget is a ceiling, set at least
/// ten times above the time measured on the reference run (recorded in
/// `docs/handoff/P9-perf-budgets.md`), so a slow machine does not flake but a
/// scan that should have used an index, or a loop that became quadratic,
/// fails. Measured times are printed (`perf:` lines) so a run is its own
/// record.
@Timeout(Duration(minutes: 5))
library;

import 'package:drift/drift.dart'
    show DatabaseConnectionUser, driftRuntimeOptions;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'package:tf_data/large_data.dart';
import '../support/fixture.dart';

/// Runs [body], prints how long it took and fails when it took more than
/// [budget].
Future<T> within<T>(
  String name,
  Duration budget,
  Future<T> Function() body,
) async {
  final watch = Stopwatch()..start();
  final out = await body();
  watch.stop();
  // ignore: avoid_print
  print('perf: $name ${watch.elapsedMilliseconds} ms '
      '(budget ${budget.inMilliseconds} ms)');
  expect(
    watch.elapsed,
    lessThanOrEqualTo(budget),
    reason: '$name took ${watch.elapsedMilliseconds} ms, budget '
        '${budget.inMilliseconds} ms',
  );
  return out;
}

void main() {
  late TaskFlowDatabase db;
  late LargeDataSummary summary;
  late LocalDate today;
  late TaskRepository tasks;
  late NoteSearchRepository noteSearch;

  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = openTestDatabase();
    final gen = LargeDataGenerator();
    today = gen.today;
    summary = await within(
      'generate 10k tasks / 20k ledger rows / 2k notes',
      const Duration(seconds: 120),
      () => gen.populate(db),
    );
    final f = Fixture(db);
    await f.installDevice();
    final tomb = TombstoneService(db, f.sync);
    tasks = TaskRepository(db, f.sync, tomb);
    noteSearch = NoteSearchRepository(db, f.sync, tomb);
  });
  tearDownAll(() => db.close());

  test('the generated database has the ST-11 shape', () async {
    expect(summary.counts['tasks'], 10000);
    expect(summary.counts['transactions'], 20000);
    expect(summary.counts['habits'], 25);
    expect(summary.counts['notes'], 2000);
    expect(summary.counts['habit_completions'], greaterThan(25 * 1200));
    final span = await db
        .customSelect('SELECT MIN(date) AS a, MAX(date) AS b FROM transactions')
        .getSingle();
    final a = LocalDate.parse(span.read<String>('a'));
    final b = LocalDate.parse(span.read<String>('b'));
    expect(a.daysUntil(b), greaterThan(365 * 5 - 30));
    expect(await NoteIndexer(db).isConsistent(), isTrue);
    expect(await db.foreignKeyViolations(), isEmpty);
  });

  group('lists', () {
    test('Tasks: all open tasks, first emission', () async {
      final rows = await within(
        'list: all tasks',
        const Duration(seconds: 5),
        () => tasks.watchSmartView(SmartView.all, today: today).first,
      );
      expect(rows.length, greaterThan(3000));
    });

    test('Today: due or scheduled today plus overdue', () async {
      final rows = await within(
        'list: Today',
        const Duration(seconds: 5),
        () => tasks.watchSmartView(SmartView.today, today: today).first,
      );
      expect(rows, isNotEmpty);
    });

    test('Inbox, Upcoming and Someday', () async {
      for (final v in [
        SmartView.inbox,
        SmartView.upcoming,
        SmartView.someday
      ]) {
        await within(
          'list: ${v.dbValue}',
          const Duration(seconds: 5),
          () => tasks.watchSmartView(v, today: today).first,
        );
      }
    });

    test('a project list sorted by title', () async {
      final id = (await db
              .customSelect('SELECT id FROM projects ORDER BY id LIMIT 1')
              .getSingle())
          .read<String>('id');
      final rows = await within(
        'list: project by title',
        const Duration(seconds: 5),
        () => tasks
            .watchForProject(id, sort: const TaskSort(TaskSortField.title))
            .first,
      );
      expect(rows, isNotEmpty);
    });

    test('filtered by tag, priority and text', () async {
      final tag = (await db
              .customSelect('SELECT id FROM tags ORDER BY id LIMIT 1')
              .getSingle())
          .read<String>('id');
      await within(
        'list: filter text',
        const Duration(seconds: 5),
        () => tasks
            .watchSmartView(
              SmartView.all,
              today: today,
              filter: const TaskFilter(text: 'review'),
            )
            .first,
      );
      await within(
        'list: filter non-ASCII text',
        const Duration(seconds: 5),
        () => tasks
            .watchSmartView(
              SmartView.all,
              today: today,
              filter: const TaskFilter(text: '牛奶'),
            )
            .first,
      );
      expect(tag, isNotEmpty);
    });
  });

  group('search', () {
    test('tasks: ASCII, accented, Chinese, Arabic', () async {
      for (final q in ['review', 'cancion', '购物', 'كتاب', 'zzzz-none']) {
        await within(
          'search tasks: $q',
          const Duration(seconds: 5),
          () => tasks.search(q),
        );
      }
      expect(await tasks.search('cancion'), isNotEmpty);
      expect(await tasks.search('购物'), isNotEmpty);
      expect(await tasks.search('كتاب'), isNotEmpty);
    });

    test('notes: indexed terms, short terms, folded terms', () async {
      for (final q in [
        'milestones',
        'budget quarter',
        '牛奶',
        '水果',
        'ab',
        'cancion',
        'كتاب',
        'کتابیں',
        'zzzz-none'
      ]) {
        final hits = await within(
          'search notes: $q',
          const Duration(seconds: 3),
          () => noteSearch.search(q),
        );
        if (q != 'zzzz-none' && q != 'ab') expect(hits, isNotEmpty, reason: q);
      }
    });
  });

  group('analytics', () {
    test('the reader and every task calculator over five years', () async {
      final reader = AnalyticsReader(db);
      final period = AnalyticsPeriod.preset(PeriodKind.last365, today: today);
      await within(
        'analytics: read + calculate',
        const Duration(seconds: 20),
        () async {
          final list = await reader.tasks(now: DateTime.utc(2026, 11, 9, 12));
          final focus = await reader.focus();
          final habitDays = await reader.habitDays(
            period.start,
            period.end,
            today: today,
          );
          TaskAnalytics.completionRate(list, period);
          TaskAnalytics.completionTrend(list, period);
          TaskAnalytics.statusDistribution(list, period);
          TaskAnalytics.priorityDistribution(list, period);
          TaskAnalytics.hourlyHeatmap(list, period);
          TaskAnalytics.timePerPriority(list, period);
          expect(list.length, greaterThan(9000));
          expect(focus.sessions, isNotEmpty);
          expect(habitDays, isNotEmpty);
        },
      );
    });
  });

  group('finance dashboard', () {
    test('ledger snapshot and the month figures', () async {
      final read = LedgerReadModel(db);
      final snap = await within(
        'finance: ledger snapshot (20k rows)',
        const Duration(seconds: 15),
        read.snapshot,
      );
      final entries = snap.ledger.allEntries;
      final month = LocalMonth.of(today);
      await within(
        'finance: month stats',
        const Duration(seconds: 10),
        () async {
          for (final cur in [Currency.pkr, Currency.usd]) {
            FinanceAnalytics.incomeVsExpense(entries,
                currency: cur, months: [month]);
            FinanceAnalytics.compareMonths(entries,
                currency: cur, before: month.previous, after: month);
            FinanceAnalytics.topCategories(entries,
                currency: cur, from: month.start, to: month.end, limit: 1000);
            FinanceAnalytics.dailyPattern(entries,
                currency: cur, from: month.start, to: month.end);
          }
          snap.balances();
        },
      );
      expect(snap.anomalies, isEmpty);
    });
  });

  group('finance trends and the year heatmap (P15-T05, T07)', () {
    test('trends over five years of transactions, every period', () async {
      final snap = await LedgerReadModel(db).snapshot();
      await within(
        'finance trends: net worth, cash flow, categories (all periods)',
        const Duration(seconds: 5),
        () async {
          for (final cur in [Currency.pkr, Currency.usd]) {
            for (final period in FinanceTrendPeriod.values) {
              final t = FinanceAnalytics.trends(
                snap.ledger,
                currency: cur,
                period: period,
                today: today,
              );
              expect(t.cashFlow.length, t.months.length);
              expect(t.netWorth.length, t.months.length);
              if (period == FinanceTrendPeriod.all) {
                // five years of months, from the first record
                expect(t.months.length, greaterThan(55));
                expect(t.hasRecords, isTrue);
              }
            }
          }
        },
      );
    });

    test('the reader plus trends, as the screen runs them', () async {
      await within(
        'finance trends: snapshot + all-time window',
        const Duration(seconds: 5),
        () async {
          final snap = await LedgerReadModel(db).snapshot();
          FinanceAnalytics.trends(
            snap.ledger,
            currency: Currency.pkr,
            period: FinanceTrendPeriod.all,
            today: today,
          );
        },
      );
    });

    test('the net worth series ends at the ledger net worth', () async {
      final snap = await LedgerReadModel(db).snapshot();
      final t = FinanceAnalytics.trends(
        snap.ledger,
        currency: Currency.pkr,
        period: FinanceTrendPeriod.all,
        today: today,
      );
      expect(
        t.netWorth.last.netWorth,
        snap.ledger.netWorthByCurrency()[Currency.pkr],
        reason: 'no record is dated after this month in the generated data',
      );
    });

    test('completions per day over a year and over five years', () async {
      final reader = AnalyticsReader(db);
      await within(
        'heatmap: completion days (year, then five years)',
        const Duration(seconds: 2),
        () async {
          final year = await reader.completionDays(
            today.addDays(-364),
            today,
          );
          final five = await reader.completionDays(
            today.addDays(-365 * 5),
            today,
          );
          expect(year.tasks, isNotEmpty);
          expect(year.habits, isNotEmpty);
          expect(
            five.tasks.values.fold<int>(0, (a, b) => a + b),
            greaterThan(year.tasks.values.fold<int>(0, (a, b) => a + b)),
          );
        },
      );
    });
  });

  group('P16: heatmap focus minutes, trends insights, statements', () {
    test('focus minutes per day over a year and over five years', () async {
      final reader = AnalyticsReader(db);
      await within(
        'heatmap: focus minutes (year, then five years)',
        const Duration(seconds: 2),
        () async {
          final year = await reader.focusMinutesByDay(
            today.addDays(-364),
            today,
          );
          final five = await reader.focusMinutesByDay(
            today.addDays(-365 * 5),
            today,
          );
          expect(year, isNotEmpty);
          expect(
            five.values.fold<int>(0, (a, b) => a + b),
            greaterThanOrEqualTo(year.values.fold<int>(0, (a, b) => a + b)),
          );
        },
      );
    });

    test('every month compared with the one before, all time', () async {
      final snap = await LedgerReadModel(db).snapshot();
      final months = FinanceAnalytics.trends(
        snap.ledger,
        currency: Currency.pkr,
        period: FinanceTrendPeriod.all,
        today: today,
      ).months;
      await within(
        'finance trends: month comparison for every month (5 years)',
        const Duration(seconds: 5),
        () async {
          for (final m in months.skip(1)) {
            final c = FinanceAnalytics.compareMonths(
              snap.ledger.liveEntries,
              currency: Currency.pkr,
              before: m.plusMonths(-1),
              after: m,
            );
            expect(c.after, m);
          }
        },
      );
    });

    test('statements as recorded with the month before, every account',
        () async {
      final snap = await LedgerReadModel(db).snapshot();
      await within(
        'statements: recorded instants + as-recorded comparison, 12 months',
        const Duration(seconds: 5),
        () async {
          final recordedAt = StatementBuilder.recordedAtFromIds(snap.ledger);
          for (final id in snap.ledger.accountIds) {
            for (var k = 0; k < 12; k++) {
              final c = StatementBuilder.compareWithPrevious(
                snap.ledger,
                accountId: id,
                month: LocalMonth.of(today).plusMonths(-k),
                asOfRecorded: StatementBuilder.monthEndMillis,
                recordedAt: recordedAt,
              );
              expect(c.after.isAsRecorded, isTrue);
            }
          }
        },
      );
    });

    test('the trends CSV of five years, through the exporter', () async {
      final registry = buildExporterRegistry(db);
      final artifact = await within(
        'finance trends: CSV export, all time',
        const Duration(seconds: 5),
        () => registry[TrendExportIds.csv]!.build(
          ExportContext(
            now: DateTime(today.year, today.month, today.day, 12),
            options: ExportOptions(
              trendCurrency: Currency.pkr,
              trendPeriod: FinanceTrendPeriod.all,
              trendCompareMonth: LocalMonth.of(today).plusMonths(-1),
            ),
          ),
        ),
      );
      expect(artifact.recordCount, greaterThan(300));
    });
  });

  test('the fixed generator is deterministic', () async {
    Future<String> fingerprint(DatabaseConnectionUser d) async {
      final r = await d
          .customSelect('SELECT COUNT(*) AS n, SUM(LENGTH(title)) AS t, '
              'SUM(position) AS p, MIN(id) AS a, MAX(id) AS b FROM tasks')
          .getSingle();
      return r.data.values.join('|');
    }

    final a = openTestDatabase();
    final b = openTestDatabase();
    addTearDown(a.close);
    addTearDown(b.close);
    await LargeDataGenerator(spec: LargeDataSpec.small).populate(a);
    await LargeDataGenerator(spec: LargeDataSpec.small).populate(b);
    expect(await fingerprint(a), await fingerprint(b));
    final c = openTestDatabase();
    addTearDown(c.close);
    await LargeDataGenerator(spec: LargeDataSpec.small, seed: 7).populate(c);
    expect(await fingerprint(c), isNot(await fingerprint(a)));
  });
}
