/// State and actions of first-run setup and module enablement (P7-T41).
///
/// Everything is stored **per device** in `device_preferences` (the
/// [PreferenceStore]): another device keeps its own choice, which is the point
/// of a phone and a desktop showing different modules. Nothing here touches a
/// database type.
///
/// **Setup is all or nothing.** [OnboardingActions.complete] creates the
/// optional sample data first, then writes the module choice, then the
/// "setup done" marker last. If any step fails, what was created is removed
/// again and the earlier values are put back: a failed setup leaves no
/// half-configured app, and the flow can simply be run again.
library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/data_providers.dart' show preferenceStoreProvider;
import '../../di/providers.dart';
import '../../di/theme_providers.dart' show ThemeKeys;
import 'modules.dart';

/// Device preference: ISO time setup was completed or skipped.
const onboardingCompletedKey = 'onboarding.completed_at';

/// Device preference: the hidden modules, `inbox,finance`.
const modulesHiddenKey = 'modules.hidden';

/// Device preference: JSON of the sample rows this install created.
const sampleDataKey = 'onboarding.sample';

/// Whether this build shows the first-run flow at all. Off in tests (so no
/// test lands on it by accident); `main` turns it on.
final onboardingEnabledProvider = Provider<bool>((ref) => false);

/// Whether setup was completed or skipped on this device. Null-safe: a store
/// that cannot be read says "done", never traps a person in the flow.
final onboardingStatusProvider = FutureProvider<bool>((ref) async {
  try {
    final prefs = await ref.watch(preferenceStoreProvider.future);
    return await prefs.get(onboardingCompletedKey) != null;
  } on Object {
    return true;
  }
});

/// Which modules are shown. Everything is shown until the stored choice has
/// loaded, and when it can not be read.
class ModuleSelectionNotifier extends AsyncNotifier<ModuleSelection> {
  @override
  Future<ModuleSelection> build() async {
    try {
      final prefs = await ref.watch(preferenceStoreProvider.future);
      return ModuleSelection.decode(await prefs.get(modulesHiddenKey));
    } on Object {
      return ModuleSelection.all;
    }
  }

  /// Stores [selection] and publishes it. Throws when the store fails, and
  /// then nothing changed.
  Future<void> set(ModuleSelection selection) async {
    final prefs = await ref.read(preferenceStoreProvider.future);
    await prefs.set(modulesHiddenKey, selection.encode());
    state = AsyncData(selection);
  }
}

final moduleSelectionProvider =
    AsyncNotifierProvider<ModuleSelectionNotifier, ModuleSelection>(
  ModuleSelectionNotifier.new,
);

/// The destinations in the navigation. The chrome watches this.
final visibleDestinationsProvider = Provider<Set<TfDestination>>((ref) {
  final selection =
      ref.watch(moduleSelectionProvider).asData?.value ?? ModuleSelection.all;
  return selection.visibleDestinations;
});

/// Choices this device already holds from before setup ran (P13-T02): a
/// stored theme or module choice counts as a choice made, so a re-run from
/// Settings does not start the progress at nothing. A store that cannot be
/// read counts nothing (never invented progress).
final onboardingEarlierChoicesProvider =
    FutureProvider<({bool theme, bool modules})>((ref) async {
  try {
    final prefs = await ref.watch(preferenceStoreProvider.future);
    return (
      theme: await prefs.get(ThemeKeys.theme) != null,
      modules: await prefs.get(modulesHiddenKey) != null,
    );
  } on Object {
    return (theme: false, modules: false);
  }
});

/// Reads the stored module choice and first-run marker once, for the
/// bootstrap gate. `read`, not `watch`: a later change must not send the gate
/// back to its spinner and unmount the app.
final startupSettingsProvider = FutureProvider<void>((ref) async {
  try {
    await ref.read(onboardingStatusProvider.future);
    await ref.read(moduleSelectionProvider.future);
  } on Object {
    // Defaults apply.
  }
});

/// A sample task to create: its text and, optionally, a day relative to
/// today.
final class SampleTask {
  const SampleTask(this.title, {this.dayOffset, this.priority});

  final String title;
  final int? dayOffset;
  final Priority? priority;
}

/// The words of the sample data, localised by the caller at the moment of
/// creation.
final class SampleDataLabels {
  const SampleDataLabels({required this.projectName, required this.tasks});

  final String projectName;
  final List<SampleTask> tasks;
}

/// The rows setup made as sample data: the demo marker set.
final class SampleIds {
  const SampleIds({required this.projectId, required this.taskIds});

  final String projectId;
  final List<String> taskIds;

  String encode() => jsonEncode({'project': projectId, 'tasks': taskIds});

  static SampleIds? decode(String? text) {
    if (text == null) return null;
    try {
      final map = jsonDecode(text) as Map<String, Object?>;
      return SampleIds(
        projectId: map['project']! as String,
        taskIds: [for (final t in map['tasks']! as List) t as String],
      );
    } on Object {
      return null;
    }
  }
}

/// The sample rows that still exist, or null when there are none (never made,
/// removed, or deleted by the person).
final sampleDataProvider = FutureProvider<SampleIds?>((ref) async {
  try {
    final prefs = await ref.watch(preferenceStoreProvider.future);
    final ids = SampleIds.decode(await prefs.get(sampleDataKey));
    if (ids == null) return null;
    final tasks = ref.read(taskRepositoryProvider);
    final projects = ref.read(projectRepositoryProvider);
    final live = [
      for (final id in ids.taskIds)
        if (await tasks.find(id) != null) id,
    ];
    final projectLive = await projects.find(ids.projectId) != null;
    if (live.isEmpty && !projectLive) return null;
    return SampleIds(projectId: ids.projectId, taskIds: live);
  } on Object {
    return null;
  }
});

final onboardingActionsProvider = Provider<OnboardingActions>(
  OnboardingActions.new,
);

final class OnboardingActions {
  OnboardingActions(this._ref);

  final Ref _ref;

  Future<PreferenceStore> get _prefs =>
      _ref.read(preferenceStoreProvider.future);

  String _now() => _ref.read(clockProvider)().toUtc().toIso8601String();

  void _refresh() {
    _ref.invalidate(onboardingStatusProvider);
    _ref.invalidate(sampleDataProvider);
  }

  /// Applies [selection], optionally creates sample data, and marks setup
  /// done. All or nothing; throws when it could not be done, with nothing
  /// left behind.
  Future<void> complete({
    required ModuleSelection selection,
    SampleDataLabels? sample,
    void Function(int done, int total)? onProgress,
  }) async {
    final prefs = await _prefs;
    final previousHidden = await prefs.get(modulesHiddenKey);
    final previousSample = await prefs.get(sampleDataKey);
    SampleIds? created;
    try {
      if (sample != null) {
        created = await _createSample(sample, onProgress);
        await prefs.set(sampleDataKey, created.encode());
      }
      await _ref.read(moduleSelectionProvider.notifier).set(selection);
      await prefs.set(onboardingCompletedKey, _now());
    } on Object {
      if (created != null) await _removeRows(created);
      await _restore(prefs, modulesHiddenKey, previousHidden);
      await _restore(prefs, sampleDataKey, previousSample);
      _ref.invalidate(moduleSelectionProvider);
      _refresh();
      rethrow;
    }
    _refresh();
  }

  /// Marks setup done and changes nothing else.
  Future<void> skip() async {
    final prefs = await _prefs;
    await prefs.set(onboardingCompletedKey, _now());
    _refresh();
  }

  /// Shows or hides one module.
  Future<void> setModuleEnabled(AppModule module, bool enabled) async {
    final current = await _ref.read(moduleSelectionProvider.future);
    await _ref
        .read(moduleSelectionProvider.notifier)
        .set(current.withEnabled(module, enabled));
  }

  /// Removes the sample data: the tracked tasks, and the sample project when
  /// nothing else lives in it. Anything the person added is untouched.
  /// Returns how many tasks were removed.
  Future<int> removeSampleData() async {
    final prefs = await _prefs;
    final ids = SampleIds.decode(await prefs.get(sampleDataKey));
    if (ids == null) return 0;
    final removed = await _removeRows(ids);
    await prefs.remove(sampleDataKey);
    _ref.invalidate(sampleDataProvider);
    return removed;
  }

  Future<void> _restore(
      PreferenceStore prefs, String key, String? value) async {
    try {
      if (value == null) {
        await prefs.remove(key);
      } else {
        await prefs.set(key, value);
      }
    } on Object {
      // Best effort: the original failure is what the caller reports.
    }
  }

  Future<SampleIds> _createSample(
    SampleDataLabels labels,
    void Function(int done, int total)? onProgress,
  ) async {
    final projects = _ref.read(projectRepositoryProvider);
    final tasks = _ref.read(taskRepositoryProvider);
    final today = _ref.read(todayProvider);
    final taskIds = <String>[];
    String? projectId;
    final total = labels.tasks.length + 1;
    try {
      onProgress?.call(0, total);
      projectId = (await projects.create(name: labels.projectName)).id;
      onProgress?.call(1, total);
      for (final (i, t) in labels.tasks.indexed) {
        final row = await tasks.create(
          projectId: projectId,
          title: t.title,
          priority: t.priority ?? Priority.medium,
          scheduledDate:
              t.dayOffset == null ? null : today.addDays(t.dayOffset!),
          position: i,
        );
        taskIds.add(row.id);
        onProgress?.call(i + 2, total);
      }
    } on Object {
      if (projectId != null) {
        await _removeRows(SampleIds(projectId: projectId, taskIds: taskIds));
      }
      rethrow;
    }
    return SampleIds(projectId: projectId, taskIds: taskIds);
  }

  Future<int> _removeRows(SampleIds ids) async {
    final projects = _ref.read(projectRepositoryProvider);
    final tasks = _ref.read(taskRepositoryProvider);
    var removed = 0;
    for (final id in ids.taskIds) {
      try {
        if (await tasks.find(id) != null) {
          await tasks.delete(id);
          removed++;
        }
      } on Object {
        // Keep going: remove what can be removed.
      }
    }
    try {
      // The project goes only when it is empty: a task the person added to
      // it is theirs.
      if (await projects.find(ids.projectId) != null &&
          (await tasks.listForProject(ids.projectId)).isEmpty) {
        await projects.delete(ids.projectId);
      }
    } on Object {
      // Same.
    }
    return removed;
  }
}
