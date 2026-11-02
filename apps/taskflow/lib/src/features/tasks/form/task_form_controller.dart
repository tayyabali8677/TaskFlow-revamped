/// State of one open task form: the saved values, the edited values, which
/// fields have been touched, and whether a save is running.
///
/// Holds no repositories; the widget performs the write and calls [markSaved]
/// or [saveFailed]. That keeps every rule here testable without a database.
library;

import 'package:flutter/foundation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'task_form_values.dart';

class TaskFormController extends ChangeNotifier {
  TaskFormController(
    TaskFormValues initial, {
    Map<String, String> pendingTags = const {},
    bool carried = false,
    this.defaultReminderOffset = 0,
  })  : _carried = carried,
        _initial = initial,
        _values = initial,
        _nextKey = _maxKey(initial) + 1 {
    _pendingTags.addAll(pendingTags);
  }

  /// Minutes before the due time that a reminder added with "Add reminder"
  /// starts at, when the task has a due date; 0 means at the due time. Comes
  /// from Settings > Notifications.
  final int defaultReminderOffset;

  TaskFormValues _initial;
  bool _carried;
  TaskFormValues _values;
  int _nextKey;
  bool _titleTouched = false;
  bool _attempted = false;
  bool _saving = false;
  TaskFormErrors? _errors;
  final Map<String, String> _pendingProjects = {};
  final Map<String, String> _pendingTags = {};

  static int _maxKey(TaskFormValues v) => [
        -1,
        ...v.subtasks.map((s) => s.key),
        ...v.reminders.map((r) => r.key),
      ].reduce((a, b) => a > b ? a : b);

  TaskFormValues get values => _values;
  TaskFormValues get initial => _initial;
  bool get saving => _saving;

  /// Projects the user created from a picker, by temporary id. Nothing is
  /// written for them until the task is saved.
  Map<String, String> get pendingProjects => Map.unmodifiable(_pendingProjects);

  /// Tags the user created from a picker, by temporary id.
  Map<String, String> get pendingTags => Map.unmodifiable(_pendingTags);

  /// Remembers a project to create on save and returns its temporary id.
  String addPendingProject(String name) {
    final id = newPendingId('project');
    _pendingProjects[id] = name;
    notifyListeners();
    return id;
  }

  /// Remembers a tag to create on save and returns its temporary id.
  String addPendingTag(String name) {
    final id = newPendingId('tag');
    _pendingTags[id] = name;
    notifyListeners();
    return id;
  }

  /// The write for the current values, with the pending projects and tags the
  /// task refers to riding along.
  TaskDraft draft() => _values.toDraft().copyWith(
        pendingProjects: [
          for (final e in _pendingProjects.entries)
            PendingProject(tempId: e.key, name: e.value),
        ],
        pendingTags: [
          for (final e in _pendingTags.entries)
            PendingTag(tempId: e.key, name: e.value),
        ],
      );

  bool get isDirty => _carried || !_values.sameAs(_initial);

  TaskFormErrors get errors => _errors ??= validate(_values);

  bool get isValid => errors.isEmpty;

  /// Errors are shown after the user has tried to save, or (for the title)
  /// after they typed in it.
  bool get showErrors => _attempted;
  bool get showTitleError => _attempted || _titleTouched;

  void _set(TaskFormValues v) {
    _values = v;
    _errors = null;
    notifyListeners();
  }

  /// Marks a save attempt that was refused, so every error shows.
  void attemptRefused() {
    _attempted = true;
    notifyListeners();
  }

  void setTitle(String v) {
    _titleTouched = true;
    _set(_values.copyWith(title: v));
  }

  void touchTitle() {
    if (_titleTouched) return;
    _titleTouched = true;
    notifyListeners();
  }

  void setNotes(String v) => _set(_values.copyWith(notes: v));
  void setProject(String? id) => _set(_values.copyWith(projectId: id));
  void setStatus(TaskStatus s) => _set(_values.copyWith(status: s));
  void setPriority(Priority p) => _set(_values.copyWith(priority: p));
  void setDueDate(LocalDate? d) => _set(_values.copyWith(dueDate: d));
  void setDueTime(int? m) => _set(_values.copyWith(dueTimeMinute: m));
  void setStartDate(LocalDate? d) => _set(_values.copyWith(startDate: d));
  void setEstimate(int? m) => _set(_values.copyWith(estimateMinutes: m));
  void setSomeday(bool v) => _set(_values.copyWith(isSomeday: v));
  void setPinned(bool v) => _set(_values.copyWith(isPinned: v));
  void setTags(Iterable<String> ids) =>
      _set(_values.copyWith(tagIds: Set.unmodifiable(ids)));

  // ─── Subtasks ──────────────────────────────────────────────────────────

  void addSubtask(String title) => _set(_values.copyWith(subtasks: [
        ..._values.subtasks,
        SubtaskItem(key: _nextKey++, title: title),
      ]));

  void renameSubtask(int key, String title) => _set(_values.copyWith(
        subtasks: [
          for (final s in _values.subtasks)
            s.key == key ? s.copyWith(title: title) : s,
        ],
      ));

  void toggleSubtask(int key, bool done) => _set(_values.copyWith(
        subtasks: [
          for (final s in _values.subtasks)
            s.key == key ? s.copyWith(done: done) : s,
        ],
      ));

  void removeSubtask(int key) => _set(_values.copyWith(
        subtasks: [
          for (final s in _values.subtasks)
            if (s.key != key) s,
        ],
      ));

  void moveSubtask(int key, int delta) {
    final list = [..._values.subtasks];
    final from = list.indexWhere((s) => s.key == key);
    final to = from + delta;
    if (from < 0 || to < 0 || to >= list.length) return;
    list.insert(to, list.removeAt(from));
    _set(_values.copyWith(subtasks: list));
  }

  // ─── Reminders ─────────────────────────────────────────────────────────

  void addReminder() => _set(_values.copyWith(reminders: [
        ..._values.reminders,
        ReminderItem(
          key: _nextKey++,
          mode: _values.dueDate == null
              ? ReminderMode.absolute
              : defaultReminderOffset > 0
                  ? ReminderMode.beforeDue
                  : ReminderMode.atDue,
          offsetMinutes: _values.dueDate != null && defaultReminderOffset > 0
              ? defaultReminderOffset
              : null,
        ),
      ]));

  void replaceReminder(ReminderItem item) => _set(_values.copyWith(
        reminders: [
          for (final r in _values.reminders) r.key == item.key ? item : r,
        ],
      ));

  void removeReminder(int key) => _set(_values.copyWith(
        reminders: [
          for (final r in _values.reminders)
            if (r.key != key) r,
        ],
      ));

  // ─── Save lifecycle ────────────────────────────────────────────────────

  /// Starts a save. Returns false when one is already running or the values
  /// are invalid (every error then shows).
  bool beginSave() {
    if (_saving) return false;
    if (!isValid) {
      attemptRefused();
      return false;
    }
    _saving = true;
    notifyListeners();
    return true;
  }

  /// The save failed and was reverted: the edits stay, the form is usable.
  void saveFailed() {
    _saving = false;
    notifyListeners();
  }

  /// The save worked. [next] is the state the form now represents (the saved
  /// task, or fresh defaults for "save and add another").
  void markSaved(TaskFormValues next) {
    _saving = false;
    _carried = false;
    _initial = next;
    _values = next;
    _pendingProjects.clear();
    _pendingTags.clear();
    _errors = null;
    _attempted = false;
    _titleTouched = false;
    _nextKey = _maxKey(next) + 1;
    notifyListeners();
  }
}
