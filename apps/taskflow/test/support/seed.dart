/// Seeded-data builder: areas, projects, tags and tasks written through the
/// real repositories, so a test starts from rows the app could have made.
///
/// Dates are relative to [testToday], which keeps fixtures readable
/// (`today + 3`) and independent of the machine's clock.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// A small world covering every smart view, built by [Seeder.world].
class SeedWorld {
  const SeedWorld({
    required this.work,
    required this.home,
    required this.launch,
    required this.garden,
    required this.urgent,
    required this.errand,
    required this.tasks,
  });

  final AreaRow work;
  final AreaRow home;
  final ProjectRow launch;
  final ProjectRow garden;
  final TagRow urgent;
  final TagRow errand;

  /// Tasks by the key given in [Seeder.world]: `overdue`, `today`,
  /// `tomorrow`, `later`, `distant`, `inbox`, `someday`, `done`.
  final Map<String, TaskRow> tasks;
}

/// Writes fixtures through the repositories read from [container].
///
/// Call it inside `tester.runAsync` (or via `AppHarness.write`): the database
/// needs the real event loop.
class Seeder {
  Seeder(this.container, {LocalDate? today}) : today = today ?? _defaultToday;

  static final LocalDate _defaultToday = LocalDate(2026, 11, 1);

  final ProviderContainer container;

  /// The date `daysFromToday` counts from.
  final LocalDate today;

  /// [today] shifted by [days] (negative for the past).
  LocalDate day(int days) => today.addDays(days);

  Future<AreaRow> area(String name, {String? colour, int position = 0}) =>
      container
          .read(areaRepositoryProvider)
          .create(name: name, colour: colour, position: position);

  Future<ProjectRow> project(
    String name, {
    AreaRow? area,
    ProjectStatus status = ProjectStatus.active,
    int position = 0,
  }) =>
      container.read(projectRepositoryProvider).create(
            name: name,
            areaId: area?.id,
            status: status,
            position: position,
          );

  Future<TagRow> tag(String name, {String? colour}) =>
      container.read(tagRepositoryProvider).create(name: name, colour: colour);

  /// A task. [dueInDays] is relative to [today]; [tags] are attached in the
  /// same call; [completed] closes it after creation.
  Future<TaskRow> task(
    String title, {
    ProjectRow? project,
    int? dueInDays,
    Priority priority = Priority.medium,
    TaskStatus status = TaskStatus.notStarted,
    bool someday = false,
    bool pinned = false,
    String? category,
    int? estimateMinutes,
    Iterable<TagRow> tags = const [],
    bool completed = false,
    int position = 0,
  }) async {
    final repo = container.read(taskRepositoryProvider);
    var row = await repo.create(
      title: title,
      projectId: project?.id,
      dueDate: dueInDays == null ? null : day(dueInDays),
      priority: priority,
      status: status,
      isSomeday: someday,
      isPinned: pinned,
      category: category,
      estimateMinutes: estimateMinutes,
      position: position,
    );
    if (tags.isNotEmpty) {
      await container
          .read(taskTagRepositoryProvider)
          .setTagsForTask(row.id, {for (final t in tags) t.id});
    }
    if (completed) row = await repo.complete(row.id);
    return row;
  }

  Future<SubtaskRow> subtask(TaskRow task, String title, {int position = 0}) =>
      container
          .read(subtaskRepositoryProvider)
          .create(taskId: task.id, title: title, position: position);

  /// A repeating task: a template host plus its rule. [startInDays] is
  /// relative to [today]; the default is "from today".
  Future<RecurrenceRuleEntry> series(
    String title, {
    Frequency frequency = Frequency.daily,
    int startInDays = 0,
    int interval = 1,
    RecurrenceEnd end = const RecurrenceEnd.never(),
    Priority priority = Priority.medium,
  }) =>
      container.read(recurrenceRuleRepositoryProvider).createWithTemplate(
            title: title,
            priority: priority,
            rule: RecurrenceRule(
              frequency: frequency,
              startDate: day(startInDays),
              interval: interval,
              end: end,
            ),
          );

  /// `count` bare tasks named `Task 1`..`Task n`, in one go (list size tests).
  Future<void> manyTasks(int count, {int? dueInDays}) async {
    for (var i = 1; i <= count; i++) {
      await task('Task $i', dueInDays: dueInDays, position: i);
    }
  }

  /// Two areas, two projects, two tags and one task for each smart view:
  ///
  /// | key       | where it lands                              |
  /// |-----------|---------------------------------------------|
  /// | `overdue` | Today (due 3 days ago), project Launch      |
  /// | `today`   | Today, tagged urgent                        |
  /// | `tomorrow`| Upcoming                                    |
  /// | `later`   | Upcoming (due in 20 days), project Garden   |
  /// | `distant` | Anytime (due in 100 days)                   |
  /// | `inbox`   | Inbox (no date, no project, no category)    |
  /// | `someday` | Someday                                     |
  /// | `done`    | closed, listed nowhere                      |
  Future<SeedWorld> world() async {
    final work = await area('Work', position: 1);
    final home = await area('Home', position: 2);
    final launch = await project('Launch', area: work, position: 1);
    final garden = await project('Garden', area: home, position: 2);
    final urgent = await tag('urgent');
    final errand = await tag('errand');
    final tasks = <String, TaskRow>{
      'overdue': await task('Send invoice', project: launch, dueInDays: -3),
      'today': await task(
        'Write release notes',
        project: launch,
        dueInDays: 0,
        priority: Priority.high,
        tags: [urgent],
      ),
      'tomorrow': await task('Book dentist', dueInDays: 1, category: 'Health'),
      'later': await task('Plant tulips', project: garden, dueInDays: 20),
      'distant': await task('Renew passport', dueInDays: 100, category: 'Life'),
      'inbox': await task('Call the bank'),
      'someday': await task('Learn the cello', someday: true),
      'done': await task('Pay rent', dueInDays: -1, completed: true),
    };
    return SeedWorld(
      work: work,
      home: home,
      launch: launch,
      garden: garden,
      urgent: urgent,
      errand: errand,
      tasks: tasks,
    );
  }
}
