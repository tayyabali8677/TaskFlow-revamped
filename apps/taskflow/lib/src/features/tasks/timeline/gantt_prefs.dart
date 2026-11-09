/// How the Gantt was left: scale, grouping, critical path and collapsed
/// groups. Per device (`device_preferences` through the view-state store),
/// never synced.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../core/view_state/view_state_store.dart';
import 'gantt_model.dart';

const String ganttViewStateScreen = 'gantt';

@immutable
final class GanttPrefs {
  const GanttPrefs({
    this.scale = TimelineScale.week,
    this.grouping = GanttGrouping.project,
    this.critical = false,
    this.collapsed = const {},
  });

  final TimelineScale scale;
  final GanttGrouping grouping;
  final bool critical;
  final Set<String> collapsed;

  GanttPrefs copyWith({
    TimelineScale? scale,
    GanttGrouping? grouping,
    bool? critical,
    Set<String>? collapsed,
  }) =>
      GanttPrefs(
        scale: scale ?? this.scale,
        grouping: grouping ?? this.grouping,
        critical: critical ?? this.critical,
        collapsed: collapsed ?? this.collapsed,
      );
}

class GanttPrefsController extends AsyncNotifier<GanttPrefs> {
  late ViewStateStore _store;

  @override
  Future<GanttPrefs> build() async {
    _store = await ref.watch(viewStateStoreProvider.future);
    final scale = await _store.readField(ganttViewStateScreen, 'scale');
    final grouping = await _store.readField(ganttViewStateScreen, 'grouping');
    final critical = await _store.readField(ganttViewStateScreen, 'critical');
    final collapsed = await _store.readField(ganttViewStateScreen, 'collapsed');
    return GanttPrefs(
      scale: TimelineScale.fromName(scale) ?? TimelineScale.week,
      grouping: GanttGrouping.fromName(grouping) ?? GanttGrouping.project,
      critical: critical == 'true',
      collapsed: {
        for (final k in (collapsed ?? '').split('\n'))
          if (k.isNotEmpty) k,
      },
    );
  }

  GanttPrefs get _now => state.value ?? const GanttPrefs();

  void _set(GanttPrefs next, String field, String? value) {
    state = AsyncData(next);
    _store.writeField(ganttViewStateScreen, field, value);
  }

  void setScale(TimelineScale s) =>
      _set(_now.copyWith(scale: s), 'scale', s.name);

  void setGrouping(GanttGrouping g) =>
      _set(_now.copyWith(grouping: g), 'grouping', g.name);

  void setCritical(bool on) =>
      _set(_now.copyWith(critical: on), 'critical', on ? 'true' : null);

  void toggleGroup(String key) {
    final next = {..._now.collapsed};
    if (!next.remove(key)) next.add(key);
    _set(
      _now.copyWith(collapsed: next),
      'collapsed',
      next.isEmpty ? null : next.join('\n'),
    );
  }
}

final ganttPrefsProvider =
    AsyncNotifierProvider<GanttPrefsController, GanttPrefs>(
  GanttPrefsController.new,
);
