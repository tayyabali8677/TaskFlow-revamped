import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/view_state/view_state_store.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

class _FailingPrefs implements PreferenceStore {
  @override
  Future<String?> get(String key) async => throw StateError('db down');

  @override
  Future<void> set(String key, String value) async =>
      throw StateError('db down');

  @override
  Future<void> remove(String key) async => throw StateError('db down');
}

class _CountingPrefs implements PreferenceStore {
  final MemoryPreferenceStore inner = MemoryPreferenceStore();
  int sets = 0;

  @override
  Future<String?> get(String key) => inner.get(key);

  @override
  Future<void> set(String key, String value) {
    sets++;
    return inner.set(key, value);
  }

  @override
  Future<void> remove(String key) => inner.remove(key);
}

const _fast = Duration(milliseconds: 10);

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  test('nothing saved loads as all null', () async {
    final store = ViewStateStore(MemoryPreferenceStore(), debounce: _fast);
    final state = await store.load('tasks');
    expect(state.smartView, isNull);
    expect(state.sort, isNull);
    expect(state.groupBy, isNull);
    expect(state.density, isNull);
    expect(state.scrollOffset, isNull);
  });

  test('every field round-trips through the preference store', () async {
    final prefs = MemoryPreferenceStore();
    final store = ViewStateStore(prefs, debounce: _fast);
    store
      ..setSmartView('tasks', SmartView.upcoming)
      ..setSort(
          'tasks', const TaskSort(TaskSortField.priority, descending: true))
      ..setGroupBy('tasks', TaskGroupBy.project)
      ..setDensity('tasks', TfDensity.comfortable)
      ..setScrollOffset('tasks', 312.5);
    await _settle();

    // A fresh store (a restart) reads the same preferences.
    final restarted = await ViewStateStore(prefs).load('tasks');
    expect(restarted.smartView, SmartView.upcoming);
    expect(restarted.sort,
        const TaskSort(TaskSortField.priority, descending: true));
    expect(restarted.groupBy, TaskGroupBy.project);
    expect(restarted.density, TfDensity.comfortable);
    expect(restarted.scrollOffset, 312.5);
  });

  test('keys are per screen and namespaced', () async {
    final prefs = MemoryPreferenceStore();
    final store = ViewStateStore(prefs, debounce: _fast);
    store
      ..setSmartView('tasks', SmartView.today)
      ..setSmartView('inbox', SmartView.inbox);
    await _settle();
    expect(prefs.values.keys.toSet(), {
      'view.tasks.smartView',
      'view.inbox.smartView',
    });
    expect((await store.load('tasks')).smartView, SmartView.today);
    expect((await store.load('inbox')).smartView, SmartView.inbox);
  });

  test('writes are debounced: a burst is one write of the last value',
      () async {
    final prefs = _CountingPrefs();
    final store =
        ViewStateStore(prefs, debounce: const Duration(milliseconds: 40));
    for (var i = 0; i < 50; i++) {
      store.setScrollOffset('tasks', i.toDouble());
    }
    expect(prefs.sets, 0, reason: 'nothing written yet');
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(prefs.sets, 1);
    expect((await store.load('tasks')).scrollOffset, 49);
  });

  test('a read sees a write that is still waiting', () async {
    final store = ViewStateStore(MemoryPreferenceStore(),
        debounce: const Duration(hours: 1));
    store.setSmartView('tasks', SmartView.someday);
    expect((await store.load('tasks')).smartView, SmartView.someday);
    await store.dispose();
  });

  test('flush writes everything pending now', () async {
    final prefs = MemoryPreferenceStore();
    final store = ViewStateStore(prefs, debounce: const Duration(hours: 1));
    store.setGroupBy('tasks', TaskGroupBy.tag);
    expect(prefs.values, isEmpty);
    await store.flush();
    expect(prefs.values['view.tasks.groupBy'], 'tag');
    await store.dispose();
  });

  test('null clears a field; clear removes the whole screen', () async {
    final prefs = MemoryPreferenceStore();
    final store = ViewStateStore(prefs, debounce: _fast);
    store
      ..setSmartView('tasks', SmartView.all)
      ..setGroupBy('tasks', TaskGroupBy.tag);
    await _settle();
    store.setSmartView('tasks', null);
    await _settle();
    expect(prefs.values.containsKey('view.tasks.smartView'), isFalse);

    store.clear('tasks');
    await _settle();
    expect(prefs.values, isEmpty);
  });

  test('values from another version or corrupted are ignored, not thrown',
      () async {
    final prefs = MemoryPreferenceStore();
    prefs.values.addAll({
      'view.tasks.smartView': 'tomorrowish',
      'view.tasks.sort': 'priority:sideways',
      'view.tasks.groupBy': '',
      'view.tasks.density': 'huge',
      'view.tasks.scroll': 'NaN',
    });
    final state = await ViewStateStore(prefs).load('tasks');
    expect(state.smartView, isNull);
    expect(state.sort, isNull);
    expect(state.groupBy, isNull);
    expect(state.density, isNull);
    expect(state.scrollOffset, isNull);

    prefs.values['view.tasks.scroll'] = '-5';
    expect((await ViewStateStore(prefs).load('tasks')).scrollOffset, isNull);
  });

  test('negative, NaN and infinite scroll offsets are never written', () async {
    final prefs = MemoryPreferenceStore();
    final store = ViewStateStore(prefs, debounce: _fast);
    store
      ..setScrollOffset('tasks', -1)
      ..setScrollOffset('tasks', double.nan)
      ..setScrollOffset('tasks', double.infinity);
    await _settle();
    expect(prefs.values, isEmpty);
  });

  test('a failing store never throws to the caller; it is reported', () async {
    final errors = <Object>[];
    final store = ViewStateStore(
      _FailingPrefs(),
      debounce: _fast,
      onError: (e, _) => errors.add(e),
    );
    store.setSmartView('tasks', SmartView.all);
    await _settle();
    final state = await store.load('tasks');

    expect(state.smartView, isNull);
    expect(errors, isNotEmpty);
  });

  test('after dispose, writes are ignored', () async {
    final prefs = MemoryPreferenceStore();
    final store = ViewStateStore(prefs, debounce: _fast);
    await store.dispose();
    store.setSmartView('tasks', SmartView.all);
    await _settle();
    expect(prefs.values, isEmpty);
  });
}
