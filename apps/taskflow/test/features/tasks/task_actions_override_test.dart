/// `TaskActions` reads its repositories lazily: a provider override mid-session
/// (a database swap) is honoured by the very next action, never served from
/// the repository captured when the actions object was built.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/tasks/task_actions.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

final _useSecond = NotifierProvider<_Flag, bool>(_Flag.new);

class _Flag extends Notifier<bool> {
  @override
  bool build() => false;
  void flip() => state = true;
}

void main() {
  testWidgets('an override mid-session is used by the next action', (t) async {
    late TaskActions actions;
    late TaskFlowDatabase second;
    late TaskRepository secondRepo;
    late TaskRow inFirst;
    late TaskRow inSecond;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                actions = TaskActions(() => context, ref);
                return const SizedBox();
              },
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    late AppHarness app;
    app = await pumpApp(
      t,
      router: router,
      overrides: [
        taskRepositoryProvider.overrideWith((ref) {
          final first = TaskRepository(
            ref.watch(databaseProvider).requireValue,
            ref.watch(syncContextProvider).requireValue,
            ref.watch(tombstoneServiceProvider),
          );
          return ref.watch(_useSecond) ? secondRepo : first;
        }),
      ],
      seed: (s) async => inFirst = await s.task('In the first database'),
    );
    await app.settle();

    // A second database standing in for the one swapped in mid-session.
    await t.runAsync(() async {
      second = TaskFlowDatabase(NativeDatabase.memory());
      final sync = app.container.read(syncContextProvider).requireValue;
      secondRepo = TaskRepository(second, sync, TombstoneService(second, sync));
      inSecond = await secondRepo.create(title: 'In the second database');
    });
    addTearDown(() => t.runAsync(second.close));

    // Before the swap: the first repository.
    var ok = (await t.runAsync(() => actions.applyPatch(
          {inFirst.id},
          const TaskPatch(isPinned: PatchValue(true)),
          message: (l10n, n) => 'done',
          undoable: false,
        )))!;
    expect(ok, isTrue);
    expect(
        (await t.runAsync(() => app.tasks.find(inFirst.id)))!.isPinned, isTrue);

    // The swap, with the same `TaskActions` object still alive.
    app.container.read(_useSecond.notifier).flip();
    await t.pump();

    ok = (await t.runAsync(() => actions.applyPatch(
          {inSecond.id},
          const TaskPatch(isPinned: PatchValue(true)),
          message: (l10n, n) => 'done',
          undoable: false,
        )))!;
    await t.pump();
    expect(ok, isTrue, reason: 'the new repository was used');
    expect((await t.runAsync(() => secondRepo.find(inSecond.id)))!.isPinned,
        isTrue);
    // And the old one was not touched again.
    final stillFirst = (await t.runAsync(
        () => app.container.read(taskRepositoryProvider).find(inFirst.id)));
    expect(stillFirst, isNull, reason: 'reads now go to the second database');
    await t.pump(const Duration(seconds: 15));
  });
}
