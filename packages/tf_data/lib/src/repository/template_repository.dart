/// Templates (P5-T10, S-16, S-34): task templates, project templates (with
/// milestones) and note templates.
///
/// Built-ins are ordinary rows with derived ids (`builtin_templates.dart`),
/// seeded by [TemplateRepository.ensureBuiltIns] and never edited or deleted
/// by a repository: [BuiltinTemplateImmutable] says so, and "duplicate"
/// makes an editable copy. A built-in a person somehow deleted elsewhere is
/// not seeded again.
///
/// [TemplatePlan] is the pure part of applying a template (which dates the
/// items land on); [TemplateApplier] does the writing, through the ordinary
/// repositories, in ONE transaction: it all happens or none of it does.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'builtin_templates.dart';
import 'milestone_repository.dart';
import 'note_repository.dart';
import 'notes_ids.dart';
import 'project_repository.dart';
import 'sync_context.dart';
import 'task_repository.dart';
import 'tombstones.dart';

/// Thrown when something tries to change or delete a built-in template.
final class BuiltinTemplateImmutable extends StateError {
  BuiltinTemplateImmutable(String id)
      : super('Template $id is built in and cannot be changed. '
            'Duplicate it to edit a copy.');
}

/// One item of a template as the editor hands it over.
final class TemplateItemSpec {
  const TemplateItemSpec({
    required this.title,
    this.kind = 'task',
    this.dayOffset = 0,
    this.priority,
    this.estimateMinutes,
  });

  /// `task` or `milestone`.
  final String kind;
  final String title;

  /// Days after the start date.
  final int dayOffset;
  final Priority? priority;
  final int? estimateMinutes;
}

/// A template with its items in order.
final class TemplateWithItems {
  const TemplateWithItems(this.template, this.items);

  final TemplateRow template;
  final List<TemplateItemRow> items;

  bool get isBuiltIn => template.isBuiltin;
}

/// A task a template would create, with its concrete date.
final class PlannedTask {
  const PlannedTask({
    required this.title,
    required this.dueDate,
    this.priority,
    this.estimateMinutes,
  });

  final String title;
  final LocalDate dueDate;
  final Priority? priority;
  final int? estimateMinutes;
}

/// A milestone a template would create, with its concrete date.
final class PlannedMilestone {
  const PlannedMilestone({required this.name, required this.dueDate});

  final String name;
  final LocalDate dueDate;
}

/// What applying a template to a start date would create. Pure.
final class TemplatePlan {
  const TemplatePlan({required this.tasks, required this.milestones});

  final List<PlannedTask> tasks;
  final List<PlannedMilestone> milestones;

  /// Resolves [items] against [startDate]: each item lands [dayOffset] days
  /// after it (calendar days, so month ends and leap days are right).
  /// Tasks and milestones keep the template's order.
  factory TemplatePlan.resolve(
    Iterable<TemplateItemRow> items,
    LocalDate startDate,
  ) {
    final ordered = items.toList()
      ..sort((a, b) {
        final c = a.position.compareTo(b.position);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    final tasks = <PlannedTask>[];
    final milestones = <PlannedMilestone>[];
    for (final i in ordered) {
      final due = startDate.addDays(i.dayOffset);
      if (i.itemKind == 'milestone') {
        milestones.add(PlannedMilestone(name: i.title, dueDate: due));
      } else {
        tasks.add(PlannedTask(
          title: i.title,
          dueDate: due,
          priority: i.priority,
          estimateMinutes: i.estimateMinutes,
        ));
      }
    }
    return TemplatePlan(
      tasks: List.unmodifiable(tasks),
      milestones: List.unmodifiable(milestones),
    );
  }
}

/// Reads and writes `templates` and `template_items`.
final class TemplateRepository {
  TemplateRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  static const _kinds = {'task', 'project', 'note'};

  // ── built-ins ───────────────────────────────────────────────────────────

  /// Writes the built-in templates that have no row yet (a deleted one counts
  /// as having a row). One transaction; safe to call on every start. Returns
  /// how many templates it wrote.
  Future<int> ensureBuiltIns() {
    return _db.transaction(() async {
      var written = 0;
      for (final b in builtinTemplates) {
        final id = builtinTemplateId(b.key);
        final any = await _db.customSelect(
          'SELECT 1 FROM templates WHERE id = ?',
          variables: [Variable<String>(id)],
          readsFrom: {_db.templates},
        ).get();
        if (any.isNotEmpty) continue;
        final stamp = _sync.stamp();
        await _db.into(_db.templates).insert(
              TemplatesCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                kind: b.kind,
                name: b.name,
                emoji: Value(b.emoji),
                description: Value(b.description),
                category: Value(b.category),
                estimatedDays: Value(b.estimatedDays),
                body: Value(b.body),
                isBuiltin: const Value(true),
                builtinKey: Value(b.key),
              ),
            );
        for (var i = 0; i < b.items.length; i++) {
          final item = b.items[i];
          await _db.into(_db.templateItems).insert(
                TemplateItemsCompanion.insert(
                  id: builtinTemplateItemId(b.key, i),
                  hlc: stamp.hlcSql,
                  updatedAt: stamp.updatedAt,
                  lastDeviceId: stamp.deviceSql,
                  templateId: id,
                  itemKind: Value(item.kind),
                  title: item.title,
                  dayOffset: Value(item.dayOffset),
                  priority: Value(item.priority),
                  estimateMinutes: Value(item.estimateMinutes),
                  position: Value(i),
                ),
              );
        }
        written++;
      }
      return written;
    });
  }

  // ── reads ───────────────────────────────────────────────────────────────

  Future<TemplateRow?> find(String id) => (_db.select(_db.templates)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .getSingleOrNull();

  /// Live templates, built-ins first, then by category and name.
  Future<List<TemplateRow>> list({String? kind}) => _listQuery(kind).get();

  Stream<List<TemplateRow>> watchList({String? kind}) =>
      _listQuery(kind).watch();

  SimpleSelectStatement<$TemplatesTable, TemplateRow> _listQuery(
    String? kind,
  ) =>
      _db.select(_db.templates)
        ..where((t) =>
            t.deletedAt.isNull() &
            (kind == null ? const Constant(true) : t.kind.equals(kind)))
        ..orderBy([
          (t) => OrderingTerm.desc(t.isBuiltin),
          (t) => OrderingTerm.asc(t.category),
          (t) => OrderingTerm.asc(t.name),
          (t) => OrderingTerm.asc(t.id),
        ]);

  Future<List<TemplateItemRow>> itemsOf(String templateId) => (_db
          .select(_db.templateItems)
        ..where((i) => i.templateId.equals(templateId) & i.deletedAt.isNull())
        ..orderBy([
          (i) => OrderingTerm.asc(i.position),
          (i) => OrderingTerm.asc(i.id),
        ]))
      .get();

  Future<TemplateWithItems?> get(String id) async {
    final t = await find(id);
    return t == null ? null : TemplateWithItems(t, await itemsOf(id));
  }

  // ── writes ──────────────────────────────────────────────────────────────

  Future<TemplateWithItems> create({
    required String kind,
    required String name,
    String? emoji,
    String? description,
    String? category,
    Priority? defaultPriority,
    int? estimatedDays,
    String? body,
    List<TemplateItemSpec> items = const [],
  }) async {
    _checkName(name);
    _checkKind(kind);
    _checkItems(kind, items);
    if (estimatedDays != null && estimatedDays < 0) {
      throw ArgumentError.value(
          estimatedDays, 'estimatedDays', 'cannot be negative');
    }
    if (body != null && NoteDocument.tryParse(body) == null) {
      throw ArgumentError.value(body, 'body', 'is not a valid document');
    }
    return _db.transaction(() async {
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.templates).insert(
            TemplatesCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              kind: kind,
              name: name.trim(),
              emoji: Value(emoji),
              description: Value(description),
              category: Value(category),
              defaultPriority: Value(defaultPriority),
              estimatedDays: Value(estimatedDays),
              body: Value(kind == 'note' ? (body ?? emptyDeltaBody) : null),
            ),
          );
      for (var i = 0; i < items.length; i++) {
        await _insertItem(id, items[i], i, stamp);
      }
      return (await get(id))!;
    });
  }

  /// Changes a custom template's details. Refused for a built-in.
  Future<TemplateRow> update(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String?> emoji = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<String?> category = const Value.absent(),
    Value<Priority?> defaultPriority = const Value.absent(),
    Value<int?> estimatedDays = const Value.absent(),
    Value<String?> body = const Value.absent(),
  }) async {
    if (name.present) _checkName(name.value);
    if (body.present &&
        body.value != null &&
        NoteDocument.tryParse(body.value!) == null) {
      throw ArgumentError.value(body.value, 'body', 'is not a valid document');
    }
    return _db.transaction(() async {
      final existing = await _custom(id);
      final newName = name.present ? name.value.trim() : existing.name;
      final changed = newName != existing.name ||
          (emoji.present && emoji.value != existing.emoji) ||
          (description.present && description.value != existing.description) ||
          (category.present && category.value != existing.category) ||
          (defaultPriority.present &&
              defaultPriority.value != existing.defaultPriority) ||
          (estimatedDays.present &&
              estimatedDays.value != existing.estimatedDays) ||
          (body.present &&
              existing.kind == 'note' &&
              body.value != existing.body);
      if (!changed) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.templates)..where((t) => t.id.equals(id))).write(
        TemplatesCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          name: name.present ? Value(newName) : const Value.absent(),
          emoji: emoji,
          description: description,
          category: category,
          defaultPriority: defaultPriority,
          estimatedDays: estimatedDays,
          body: existing.kind == 'note' ? body : const Value.absent(),
        ),
      );
      return (await find(id))!;
    });
  }

  /// Makes the items of a custom template exactly [items], in order, writing
  /// only what differs: rows are matched by position (so ids and per-field
  /// merges survive an edit), extras are inserted and surplus rows tombstoned.
  Future<List<TemplateItemRow>> setItems(
    String templateId,
    List<TemplateItemSpec> items,
  ) async {
    return _db.transaction(() async {
      final template = await _custom(templateId);
      _checkItems(template.kind, items);
      final existing = await itemsOf(templateId);
      final stamp = _sync.stamp();
      for (var i = 0; i < items.length; i++) {
        final spec = items[i];
        if (i >= existing.length) {
          await _insertItem(templateId, spec, i, stamp);
          continue;
        }
        final row = existing[i];
        if (row.itemKind == spec.kind &&
            row.title == spec.title.trim() &&
            row.dayOffset == spec.dayOffset &&
            row.priority == spec.priority &&
            row.estimateMinutes == spec.estimateMinutes &&
            row.position == i) {
          continue;
        }
        await (_db.update(_db.templateItems)..where((x) => x.id.equals(row.id)))
            .write(
          TemplateItemsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            itemKind: Value(spec.kind),
            title: Value(spec.title.trim()),
            dayOffset: Value(spec.dayOffset),
            priority: Value(spec.priority),
            estimateMinutes: Value(spec.estimateMinutes),
            position: Value(i),
          ),
        );
      }
      for (var i = items.length; i < existing.length; i++) {
        await _tombstones.softDelete('template_items', existing[i].id);
      }
      return itemsOf(templateId);
    });
  }

  /// A custom copy of [id] (a built-in or not), in one transaction.
  Future<TemplateWithItems> duplicate(String id, {required String name}) {
    return _db.transaction(() async {
      final source = await get(id);
      if (source == null) {
        throw StateError('Template $id does not exist or is deleted.');
      }
      final t = source.template;
      return create(
        kind: t.kind,
        name: name,
        emoji: t.emoji,
        description: t.description,
        category: t.category,
        defaultPriority: t.defaultPriority,
        estimatedDays: t.estimatedDays,
        body: t.body,
        items: [
          for (final i in source.items)
            TemplateItemSpec(
              title: i.title,
              kind: i.itemKind,
              dayOffset: i.dayOffset,
              priority: i.priority,
              estimateMinutes: i.estimateMinutes,
            ),
        ],
      );
    });
  }

  /// A task template from existing tasks: each task's title, priority and
  /// estimate, and its due date as days after the earliest one (tasks without
  /// a due date land on day 0). In the order of [taskIds]. One transaction.
  Future<TemplateWithItems> createFromTasks({
    required String name,
    required List<String> taskIds,
    String? emoji,
    String? category,
  }) {
    return _db.transaction(() async {
      final tasks = await _liveTasks(taskIds);
      if (tasks.isEmpty) {
        throw ArgumentError.value(taskIds, 'taskIds', 'names no live task');
      }
      return create(
        kind: 'task',
        name: name,
        emoji: emoji,
        category: category,
        items: _specsFromTasks(tasks),
      );
    });
  }

  /// A project template from a live project: its milestones and tasks, dated
  /// as days after the earliest date among them.
  Future<TemplateWithItems> createFromProject({
    required String name,
    required String projectId,
    String? emoji,
    String? category,
  }) {
    return _db.transaction(() async {
      final project = await _db.customSelect(
        'SELECT 1 FROM projects WHERE id = ? AND deleted_at IS NULL',
        variables: [Variable<String>(projectId)],
      ).get();
      if (project.isEmpty) {
        throw StateError('Project $projectId does not exist or is deleted.');
      }
      final taskRows = await _db.customSelect(
        'SELECT id FROM tasks WHERE project_id = ? AND deleted_at IS NULL '
        'AND is_template = 0 ORDER BY position, id',
        variables: [Variable<String>(projectId)],
      ).get();
      final tasks =
          await _liveTasks([for (final r in taskRows) r.read<String>('id')]);
      final milestones = await _db.customSelect(
        'SELECT name, due_date FROM milestones WHERE project_id = ? '
        'AND deleted_at IS NULL ORDER BY position, id',
        variables: [Variable<String>(projectId)],
      ).get();
      final dates = <LocalDate>[
        for (final t in tasks)
          if (t.dueDate != null) t.dueDate!,
        for (final m in milestones)
          if (m.read<String?>('due_date') != null)
            LocalDate.parse(m.read<String>('due_date')),
      ];
      final base = dates.isEmpty
          ? null
          : dates.reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
      int offset(LocalDate? d) =>
          d == null || base == null ? 0 : base.daysUntil(d);
      return create(
        kind: 'project',
        name: name,
        emoji: emoji,
        category: category,
        estimatedDays: dates.isEmpty
            ? null
            : offset(dates.reduce((a, b) => a.compareTo(b) >= 0 ? a : b)),
        items: [
          for (final m in milestones)
            TemplateItemSpec(
              kind: 'milestone',
              title: m.read<String>('name'),
              dayOffset: offset(m.read<String?>('due_date') == null
                  ? null
                  : LocalDate.parse(m.read<String>('due_date'))),
            ),
          ..._specsFromTasks(tasks),
        ],
      );
    });
  }

  /// Soft-deletes a custom template with its items. Refused for a built-in.
  Future<SubtreeCounts> delete(String id) async {
    await _custom(id);
    return _tombstones.softDelete('templates', id);
  }

  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('templates', id, expectedHlc: expectedHlc);

  // ── internals ───────────────────────────────────────────────────────────

  Future<TemplateRow> _custom(String id) async {
    final t = await find(id);
    if (t == null) {
      throw StateError('Template $id does not exist or is deleted.');
    }
    if (t.isBuiltin) throw BuiltinTemplateImmutable(id);
    return t;
  }

  Future<void> _insertItem(
    String templateId,
    TemplateItemSpec spec,
    int position,
    Stamp stamp,
  ) =>
      _db.into(_db.templateItems).insert(
            TemplateItemsCompanion.insert(
              id: Uuid.v7().toString(),
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              templateId: templateId,
              itemKind: Value(spec.kind),
              title: spec.title.trim(),
              dayOffset: Value(spec.dayOffset),
              priority: Value(spec.priority),
              estimateMinutes: Value(spec.estimateMinutes),
              position: Value(position),
            ),
          );

  Future<List<TaskRow>> _liveTasks(List<String> ids) async {
    if (ids.isEmpty) return const [];
    final rows = await (_db.select(_db.tasks)
          ..where((t) => t.id.isIn(ids) & t.deletedAt.isNull()))
        .get();
    final byId = {for (final r in rows) r.id: r};
    return [
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ];
  }

  List<TemplateItemSpec> _specsFromTasks(List<TaskRow> tasks) {
    final dates = [
      for (final t in tasks)
        if (t.dueDate != null) t.dueDate!,
    ];
    final base = dates.isEmpty
        ? null
        : dates.reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
    return [
      for (final t in tasks)
        TemplateItemSpec(
          title: t.title,
          dayOffset: t.dueDate == null || base == null
              ? 0
              : base.daysUntil(t.dueDate!),
          priority: t.priority,
          estimateMinutes: t.estimateMinutes,
        ),
    ];
  }

  static void _checkName(String name) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
  }

  static void _checkKind(String kind) {
    if (!_kinds.contains(kind)) {
      throw ArgumentError.value(kind, 'kind', 'must be task, project or note');
    }
  }

  static void _checkItems(String kind, List<TemplateItemSpec> items) {
    if (kind == 'note' && items.isNotEmpty) {
      throw ArgumentError.value(items, 'items', 'a note template has no items');
    }
    for (final i in items) {
      if (i.title.trim().isEmpty) {
        throw ArgumentError.value(i.title, 'title', 'cannot be blank');
      }
      if (i.kind != 'task' && i.kind != 'milestone') {
        throw ArgumentError.value(i.kind, 'kind', 'must be task or milestone');
      }
      if (i.kind == 'milestone' && kind != 'project') {
        throw ArgumentError.value(
            i.kind, 'kind', 'only a project template has milestones');
      }
      if (i.dayOffset < 0) {
        throw ArgumentError.value(
            i.dayOffset, 'dayOffset', 'cannot be negative');
      }
      if (i.estimateMinutes != null && i.estimateMinutes! < 0) {
        throw ArgumentError.value(
            i.estimateMinutes, 'estimateMinutes', 'cannot be negative');
      }
    }
  }
}

/// What [TemplateApplier.apply] created.
final class TemplateApplication {
  const TemplateApplication({
    required this.taskIds,
    required this.milestoneIds,
    this.projectId,
    this.noteId,
  });

  final List<String> taskIds;
  final List<String> milestoneIds;

  /// The project a project template created.
  final String? projectId;

  /// The note a note template created.
  final String? noteId;

  int get total =>
      taskIds.length +
      milestoneIds.length +
      (projectId == null ? 0 : 1) +
      (noteId == null ? 0 : 1);
}

/// Applies a template: writes everything through the ordinary repositories in
/// ONE transaction. A failure at any step rolls the lot back, so "5 tasks
/// created" or "nothing was created" are the only two outcomes (SI S-16).
final class TemplateApplier {
  TemplateApplier(
    this._db,
    this._templates,
    this._tasks,
    this._projects,
    this._milestones,
    this._notes, {
    this.beforeEach,
  });

  final TaskFlowDatabase _db;
  final TemplateRepository _templates;
  final TaskRepository _tasks;
  final ProjectRepository _projects;
  final MilestoneRepository _milestones;
  final NoteRepository _notes;

  /// Test seam: called before each item is written, with its index (0 based,
  /// across milestones then tasks). Throwing from it proves the rollback.
  final Future<void> Function(int index)? beforeEach;

  /// Applies [templateId] starting [startDate].
  ///
  /// * `task`: creates the tasks, in [projectId] when given.
  /// * `project`: creates the project [projectName] (in [areaId]), its
  ///   milestones and its tasks. [projectName] is required.
  /// * `note`: creates a note titled [projectName] (or the template's name) in
  ///   [folderId].
  Future<TemplateApplication> apply(
    String templateId, {
    required LocalDate startDate,
    String? projectId,
    String? projectName,
    String? areaId,
    String? folderId,
  }) {
    return _db.transaction(() async {
      final t = await _templates.get(templateId);
      if (t == null) {
        throw StateError('Template $templateId does not exist or is deleted.');
      }
      var step = 0;
      Future<void> tick() async => beforeEach?.call(step++);

      if (t.template.kind == 'note') {
        await tick();
        final note = await _notes.create(
          title: (projectName?.trim().isNotEmpty ?? false)
              ? projectName!.trim()
              : t.template.name,
          body: t.template.body,
          bodyFormat: t.template.bodyFormat,
          folderId: folderId,
        );
        return TemplateApplication(
            taskIds: const [], milestoneIds: const [], noteId: note.id);
      }

      final plan = TemplatePlan.resolve(t.items, startDate);
      var targetProject = projectId;
      final milestoneIds = <String>[];
      if (t.template.kind == 'project') {
        if (projectName == null || projectName.trim().isEmpty) {
          throw ArgumentError.value(
              projectName, 'projectName', 'a project template needs a name');
        }
        await tick();
        final project = await _projects.create(
          areaId: areaId,
          name: projectName.trim(),
          startDate: startDate,
        );
        targetProject = project.id;
        for (final m in plan.milestones) {
          await tick();
          milestoneIds.add((await _milestones.create(
            projectId: project.id,
            name: m.name,
            dueDate: m.dueDate,
          ))
              .id);
        }
      }
      final taskIds = <String>[];
      for (final p in plan.tasks) {
        await tick();
        final task = await _tasks.create(
          projectId: targetProject,
          title: p.title,
          dueDate: p.dueDate,
          priority: p.priority ?? Priority.medium,
          estimateMinutes: p.estimateMinutes,
        );
        taskIds.add(task.id);
      }
      return TemplateApplication(
        taskIds: taskIds,
        milestoneIds: milestoneIds,
        projectId: t.template.kind == 'project' ? targetProject : null,
      );
    });
  }
}
