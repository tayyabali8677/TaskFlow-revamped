/// What the Projects screen shows: status filter, layout, area filter, search
/// text and which area groups are collapsed. Status, layout and the collapsed
/// groups are remembered through the view-state store (03 section 5); the
/// search text and the area filter are not (they are a momentary question).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/view_state/view_state_store.dart';

/// Which projects the status filter keeps.
enum ProjectStatusFilter {
  active(ProjectStatus.active),
  paused(ProjectStatus.paused),
  completed(ProjectStatus.completed),
  archived(ProjectStatus.archived),
  all(null);

  const ProjectStatusFilter(this.status);

  final ProjectStatus? status;

  bool keeps(ProjectStatus s) => status == null || status == s;
}

enum ProjectsLayout { cards, list }

/// The area filter value for "projects with no area".
const String noAreaFilter = '_none';

/// The group key of projects with no area (collapse state).
const String noAreaGroupKey = '_none';

class ProjectsView {
  const ProjectsView({
    this.status = ProjectStatusFilter.active,
    this.layout = ProjectsLayout.cards,
    this.areaId,
    this.query = '',
    this.collapsed = const {},
  });

  final ProjectStatusFilter status;
  final ProjectsLayout layout;

  /// An area id, [noAreaFilter], or null for every area.
  final String? areaId;
  final String query;

  /// Group keys (area ids, [noAreaGroupKey]) the user collapsed.
  final Set<String> collapsed;

  /// Whether anything narrows the list beyond the default view.
  bool get isFiltered =>
      status != ProjectStatusFilter.active ||
      areaId != null ||
      query.trim().isNotEmpty;

  ProjectsView copyWith({
    ProjectStatusFilter? status,
    ProjectsLayout? layout,
    String? areaId,
    bool clearArea = false,
    String? query,
    Set<String>? collapsed,
  }) =>
      ProjectsView(
        status: status ?? this.status,
        layout: layout ?? this.layout,
        areaId: clearArea ? null : areaId ?? this.areaId,
        query: query ?? this.query,
        collapsed: collapsed ?? this.collapsed,
      );
}

/// One group as shown: the area (null = no area) and its visible projects.
class VisibleGroup {
  const VisibleGroup(this.area, this.projects, {required this.total});

  final AreaRow? area;
  final List<ProjectRow> projects;

  /// How many projects the area holds in every status (an empty list under a
  /// filter reads differently from an empty area).
  final int total;

  String get key => area?.id ?? noAreaGroupKey;
}

/// Applies [view] to [groups]. Pure, so the rules are testable without a UI.
///
/// Empty areas stay (so a person can add the first project to one) unless a
/// search or the area filter is narrowing the list.
List<VisibleGroup> visibleGroups(List<ProjectGroup> groups, ProjectsView view) {
  final needle = tfFoldText(view.query.trim());
  final out = <VisibleGroup>[];
  for (final g in groups) {
    final key = g.area?.id ?? noAreaGroupKey;
    if (view.areaId != null && view.areaId != key) continue;
    final kept = [
      for (final p in g.projects)
        if (view.status.keeps(p.projectStatus) &&
            (needle.isEmpty ||
                tfFoldText(p.name).contains(needle) ||
                tfFoldText(p.description ?? '').contains(needle)))
          p,
    ];
    final showEmpty = needle.isEmpty && g.area != null;
    if (kept.isEmpty && !showEmpty) continue;
    out.add(VisibleGroup(g.area, kept, total: g.projects.length));
  }
  return out;
}

class ProjectsViewNotifier extends Notifier<ProjectsView> {
  static const _screen = 'projects';

  @override
  ProjectsView build() {
    _restore();
    return const ProjectsView();
  }

  Future<void> _restore() async {
    try {
      final store = await ref.read(viewStateStoreProvider.future);
      final status = await store.readField(_screen, 'status');
      final layout = await store.readField(_screen, 'layout');
      final collapsed = await store.readField(_screen, 'collapsed');
      if (!ref.mounted) return;
      state = state.copyWith(
        status: ProjectStatusFilter.values
                .where((v) => v.name == status)
                .firstOrNull ??
            state.status,
        layout: ProjectsLayout.values
                .where((v) => v.name == layout)
                .firstOrNull ??
            state.layout,
        collapsed: collapsed == null || collapsed.isEmpty
            ? state.collapsed
            : collapsed.split(',').toSet(),
      );
    } on Object {
      // Remembering is a convenience; the defaults are fine.
    }
  }

  Future<void> _write(String field, String? value) async {
    try {
      final store = await ref.read(viewStateStoreProvider.future);
      store.writeField(_screen, field, value);
    } on Object {
      // See _restore.
    }
  }

  void setStatus(ProjectStatusFilter value) {
    state = state.copyWith(status: value);
    _write('status', value.name);
  }

  void setLayout(ProjectsLayout value) {
    state = state.copyWith(layout: value);
    _write('layout', value.name);
  }

  void setArea(String? areaId) => state =
      areaId == null ? state.copyWith(clearArea: true) : state.copyWith(areaId: areaId);

  void setQuery(String value) => state = state.copyWith(query: value);

  void clearFilters() => state = ProjectsView(
        layout: state.layout,
        collapsed: state.collapsed,
      );

  void toggleCollapsed(String key) {
    final next = {...state.collapsed};
    if (!next.remove(key)) next.add(key);
    state = state.copyWith(collapsed: next);
    _write('collapsed', next.isEmpty ? null : next.join(','));
  }
}

final projectsViewProvider =
    NotifierProvider<ProjectsViewNotifier, ProjectsView>(
  ProjectsViewNotifier.new,
);
