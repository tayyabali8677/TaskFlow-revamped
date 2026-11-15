/// Saved views (S-12): a named set of Tasks list settings, kept on this device.
///
/// A view stores *what the list shows and how*: the view mode, the smart view,
/// the sort and grouping, and the filters (search text, project, tag,
/// priorities, statuses). It stores ids and enum names, never names of
/// projects or tags, so renaming one keeps the view working, and a deleted one
/// is noticed when the view is applied (`resolveSavedView`).
///
/// **Storage is a device preference** (decision D-11: device only first): one
/// JSON text under [savedViewsKey] in `device_preferences`, which is excluded
/// from backups and sync. The text carries a version field ([savedViewsVersion])
/// and is read leniently: a damaged text reads as no views, an entry that is
/// unusable is skipped, an unknown mode or sort falls back to the default, and
/// fields a newer build added are ignored, so no version of the app ever fails
/// to start because of this value.
///
/// Pure Dart: nothing here reads storage or a widget.
library;

import 'dart:convert';

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../task_list_state.dart';
import '../view_mode.dart';

/// Device preference key.
const String savedViewsKey = 'tasks.saved_views';

/// The version this build writes.
const int savedViewsVersion = 1;

/// The most views a device keeps.
const int savedViewsMax = 20;

/// The longest view name.
const int savedViewNameMax = 40;

/// One saved view.
final class SavedView {
  const SavedView({
    required this.id,
    required this.name,
    this.mode = TasksViewMode.list,
    this.smartView = SmartView.all,
    this.sort = TaskSort.byDue,
    this.groupBy = TaskGroupBy.none,
    this.text = '',
    this.projectId,
    this.tagId,
    this.priorities = const {},
    this.statuses = const {},
  });

  /// Takes the current list settings as a view called [name].
  factory SavedView.capture({
    required String id,
    required String name,
    required TaskListPrefs prefs,
    required TaskListFilters filters,
  }) =>
      SavedView(
        id: id,
        name: name.trim(),
        mode: prefs.mode,
        smartView: prefs.view,
        sort: prefs.sort,
        groupBy: prefs.groupBy,
        text: filters.text.trim(),
        projectId: filters.projectId,
        tagId: filters.tagId,
        priorities: filters.priorities,
        statuses: filters.statuses,
      );

  final String id;
  final String name;
  final TasksViewMode mode;
  final SmartView smartView;
  final TaskSort sort;
  final TaskGroupBy groupBy;
  final String text;
  final String? projectId;
  final String? tagId;
  final Set<Priority> priorities;
  final Set<TaskStatus> statuses;

  /// True when the view holds any filter (not counting the sort and grouping).
  bool get hasFilters =>
      text.isNotEmpty ||
      projectId != null ||
      tagId != null ||
      priorities.isNotEmpty ||
      statuses.isNotEmpty;

  SavedView copyWith({String? name}) => SavedView(
        id: id,
        name: name ?? this.name,
        mode: mode,
        smartView: smartView,
        sort: sort,
        groupBy: groupBy,
        text: text,
        projectId: projectId,
        tagId: tagId,
        priorities: priorities,
        statuses: statuses,
      );

  /// The filters as the Tasks list holds them.
  TaskListFilters get filters => TaskListFilters(
        text: text,
        projectId: projectId,
        tagId: tagId,
        priorities: priorities,
        statuses: statuses,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'mode': mode.name,
        'view': smartView.dbValue,
        'sort': _sortName(sort.field),
        'desc': sort.descending,
        'group': groupBy.name,
        if (text.isNotEmpty) 'text': text,
        if (projectId != null) 'project': projectId,
        if (tagId != null) 'tag': tagId,
        if (priorities.isNotEmpty)
          'priorities': [for (final p in priorities) p.dbValue]..sort(),
        if (statuses.isNotEmpty)
          'statuses': [for (final s in statuses) s.dbValue]..sort(),
      };

  /// Reads one entry; null when it has no usable id or name. Every other
  /// field falls back to its default, so an entry written by an older or newer
  /// build still loads.
  static SavedView? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final name = raw['name'];
    if (id is! String || id.isEmpty || name is! String) return null;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    final sortField = _sortField(raw['sort']);
    return SavedView(
      id: id,
      name: trimmed.length > savedViewNameMax
          ? trimmed.substring(0, savedViewNameMax)
          : trimmed,
      mode: TasksViewMode.fromName(_string(raw['mode'])) ?? TasksViewMode.list,
      smartView: _smartView(raw['view']),
      sort: sortField == null
          ? TaskSort.byDue
          : TaskSort(sortField, descending: raw['desc'] == true),
      groupBy:
          _enumByName(TaskGroupBy.values, raw['group']) ?? TaskGroupBy.none,
      text: _string(raw['text'])?.trim() ?? '',
      projectId: _nonBlank(raw['project']),
      tagId: _nonBlank(raw['tag']),
      priorities: {
        for (final v in _list(raw['priorities']))
          if (_priority(v) case final p?) p,
      },
      statuses: {
        for (final v in _list(raw['statuses']))
          if (_status(v) case final s?) s,
      },
    );
  }

  static String? _string(Object? v) => v is String ? v : null;
  static String? _nonBlank(Object? v) =>
      v is String && v.trim().isNotEmpty ? v : null;
  static List<Object?> _list(Object? v) => v is List ? v : const [];

  static T? _enumByName<T extends Enum>(List<T> values, Object? name) {
    if (name is! String) return null;
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }

  static SmartView _smartView(Object? v) {
    if (v is String) {
      for (final s in SmartView.values) {
        if (s.dbValue == v) return s;
      }
    }
    return SmartView.all;
  }

  static Priority? _priority(Object? v) {
    if (v is! String) return null;
    for (final p in Priority.values) {
      if (p.dbValue == v) return p;
    }
    return null;
  }

  static TaskStatus? _status(Object? v) {
    if (v is! String) return null;
    for (final s in TaskStatus.values) {
      if (s.dbValue == v) return s;
    }
    return null;
  }

  static String _sortName(TaskSortField f) => f.name;

  static TaskSortField? _sortField(Object? v) => _enumByName(
        TaskSortField.values,
        v,
      );
}

/// Why a name was refused, or [ok].
enum SavedViewNameCheck { ok, empty, tooLong, duplicate, full }

/// The saved views of a device, in the order the person keeps them.
final class SavedViews {
  const SavedViews([this.views = const []]);

  final List<SavedView> views;

  bool get isFull => views.length >= savedViewsMax;
  bool get isEmpty => views.isEmpty;

  SavedView? byId(String id) {
    for (final v in views) {
      if (v.id == id) return v;
    }
    return null;
  }

  /// Whether [name] may be used for a new view, or for renaming [exceptId].
  /// Names are compared trimmed and without regard to case: "Work" and
  /// "work " are the same name.
  SavedViewNameCheck checkName(String name, {String? exceptId}) {
    final t = name.trim();
    if (t.isEmpty) return SavedViewNameCheck.empty;
    if (t.length > savedViewNameMax) return SavedViewNameCheck.tooLong;
    final folded = t.toLowerCase();
    for (final v in views) {
      if (v.id != exceptId && v.name.toLowerCase() == folded) {
        return SavedViewNameCheck.duplicate;
      }
    }
    if (exceptId == null && isFull) return SavedViewNameCheck.full;
    return SavedViewNameCheck.ok;
  }

  SavedViews added(SavedView view) => SavedViews([...views, view]);

  SavedViews renamed(String id, String name) => SavedViews([
        for (final v in views) v.id == id ? v.copyWith(name: name.trim()) : v,
      ]);

  SavedViews removed(String id) => SavedViews([
        for (final v in views)
          if (v.id != id) v
      ]);

  /// Puts [view] back at [index] (clamped). Used by Undo of a delete.
  SavedViews inserted(SavedView view, int index) {
    final next = [...views];
    next.insert(index.clamp(0, next.length), view);
    return SavedViews(next);
  }

  /// `{"v":1,"views":[...]}`.
  String encode() => jsonEncode({
        'v': savedViewsVersion,
        'views': [for (final v in views) v.toJson()],
      });

  /// Reads what [encode] wrote. Null, empty, damaged or unrecognised text reads
  /// as no views. Entries that cannot be used, repeated ids and anything past
  /// [savedViewsMax] are dropped.
  static SavedViews decode(String? text) {
    if (text == null || text.trim().isEmpty) return const SavedViews();
    final Object? root;
    try {
      root = jsonDecode(text);
    } on FormatException {
      return const SavedViews();
    }
    if (root is! Map) return const SavedViews();
    final list = root['views'];
    if (list is! List) return const SavedViews();
    final seen = <String>{};
    final out = <SavedView>[];
    for (final raw in list) {
      final v = SavedView.fromJson(raw);
      if (v == null || !seen.add(v.id)) continue;
      out.add(v);
      if (out.length >= savedViewsMax) break;
    }
    return SavedViews(out);
  }
}

/// What applying a view could not honour: the project or tag it names is gone.
final class SavedViewResolution {
  const SavedViewResolution({
    required this.view,
    required this.missingProject,
    required this.missingTag,
  });

  /// The view with the missing parts removed: apply this one.
  final SavedView view;
  final bool missingProject;
  final bool missingTag;

  bool get hasMissing => missingProject || missingTag;
}

/// Checks [view] against the projects and tags that exist. A part that names
/// something gone falls back to "no filter".
SavedViewResolution resolveSavedView(
  SavedView view, {
  required Set<String> projectIds,
  required Set<String> tagIds,
}) {
  final missingProject =
      view.projectId != null && !projectIds.contains(view.projectId);
  final missingTag = view.tagId != null && !tagIds.contains(view.tagId);
  final resolved = SavedView(
    id: view.id,
    name: view.name,
    mode: view.mode,
    smartView: view.smartView,
    sort: view.sort,
    groupBy: view.groupBy,
    text: view.text,
    projectId: missingProject ? null : view.projectId,
    tagId: missingTag ? null : view.tagId,
    priorities: view.priorities,
    statuses: view.statuses,
  );
  return SavedViewResolution(
    view: resolved,
    missingProject: missingProject,
    missingTag: missingTag,
  );
}
