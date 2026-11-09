/// The automation rule model (S-79, S-80).
///
/// A rule is one **trigger**, zero or more **conditions** (all must hold) and
/// one or more **actions**. The old app had one trigger and one action per
/// rule with JSON parameters in strings; this model is typed, so an invalid
/// parameter cannot be saved and the builder, the list summary and the engine
/// all read the same structure. A rule imports from the old shape as one
/// trigger, no conditions, one action.
///
/// Nothing here does I/O or reads a clock. Time is passed in as a
/// [LocalDate] and a minute of the day.
library;

import '../enums/priority.dart';
import '../enums/task_status.dart';
import '../value_objects/local_date.dart';

// -- triggers -----------------------------------------------------------------

/// The six triggers of S-80.
enum TriggerKind {
  statusChanged('status_changed'),
  dueDateReached('due_date_reached'),
  daysBeforeDue('days_before_due'),
  timeOfDay('time_of_day'),
  taskCompleted('task_completed'),
  taskCreated('task_created');

  const TriggerKind(this.wire);

  /// Stable string in storage. Never derive it from [name].
  final String wire;

  /// Whether the trigger is time-driven (fired by a tick or a daily sweep)
  /// rather than by a change to a task.
  bool get isTimeBased =>
      this == dueDateReached || this == daysBeforeDue || this == timeOfDay;

  /// Whether an event of this kind is about one task. Time of day is not.
  bool get hasTaskContext => this != timeOfDay;

  static TriggerKind fromWire(String value) => values.firstWhere(
        (k) => k.wire == value,
        orElse: () => throw FormatException('unknown trigger "$value"'),
      );
}

sealed class AutomationTrigger {
  const AutomationTrigger();

  TriggerKind get kind;

  Map<String, Object?> toJson();

  static AutomationTrigger fromJson(Map<String, Object?> json) {
    final kind = TriggerKind.fromWire(_str(json, 'kind'));
    switch (kind) {
      case TriggerKind.statusChanged:
        return StatusChangedTrigger(
          from: _statusOrNull(json['from']),
          to: _statusOrNull(json['to']),
        );
      case TriggerKind.dueDateReached:
        return const DueDateReachedTrigger();
      case TriggerKind.daysBeforeDue:
        return DaysBeforeDueTrigger(days: _int(json, 'days'));
      case TriggerKind.timeOfDay:
        return TimeOfDayTrigger(
          minuteOfDay: _int(json, 'minuteOfDay'),
          weekdays: {
            for (final w in (json['weekdays'] as List<Object?>? ?? const []))
              w as int,
          },
        );
      case TriggerKind.taskCompleted:
        return const TaskCompletedTrigger();
      case TriggerKind.taskCreated:
        return const TaskCreatedTrigger();
    }
  }
}

/// A task's status changed, optionally from and to given statuses.
final class StatusChangedTrigger extends AutomationTrigger {
  const StatusChangedTrigger({this.from, this.to});

  /// Null means any.
  final TaskStatus? from;
  final TaskStatus? to;

  @override
  TriggerKind get kind => TriggerKind.statusChanged;

  @override
  Map<String, Object?> toJson() => {
        'kind': kind.wire,
        'from': from?.dbValue,
        'to': to?.dbValue,
      };
}

/// A task's due date is today.
final class DueDateReachedTrigger extends AutomationTrigger {
  const DueDateReachedTrigger();

  @override
  TriggerKind get kind => TriggerKind.dueDateReached;

  @override
  Map<String, Object?> toJson() => {'kind': kind.wire};
}

/// A task is due in [days] days.
final class DaysBeforeDueTrigger extends AutomationTrigger {
  const DaysBeforeDueTrigger({required this.days});

  final int days;

  @override
  TriggerKind get kind => TriggerKind.daysBeforeDue;

  @override
  Map<String, Object?> toJson() => {'kind': kind.wire, 'days': days};
}

/// A time of day, on every day or on chosen ISO weekdays (1 Monday .. 7
/// Sunday). It has no task, so it can only create a task or notify.
final class TimeOfDayTrigger extends AutomationTrigger {
  const TimeOfDayTrigger({required this.minuteOfDay, this.weekdays = const {}});

  /// Minutes after local midnight, 0..1439.
  final int minuteOfDay;

  /// Empty means every day.
  final Set<int> weekdays;

  @override
  TriggerKind get kind => TriggerKind.timeOfDay;

  @override
  Map<String, Object?> toJson() => {
        'kind': kind.wire,
        'minuteOfDay': minuteOfDay,
        'weekdays': weekdays.toList()..sort(),
      };
}

final class TaskCompletedTrigger extends AutomationTrigger {
  const TaskCompletedTrigger();

  @override
  TriggerKind get kind => TriggerKind.taskCompleted;

  @override
  Map<String, Object?> toJson() => {'kind': kind.wire};
}

final class TaskCreatedTrigger extends AutomationTrigger {
  const TaskCreatedTrigger();

  @override
  TriggerKind get kind => TriggerKind.taskCreated;

  @override
  Map<String, Object?> toJson() => {'kind': kind.wire};
}

// -- conditions ---------------------------------------------------------------

enum ConditionField {
  priority('priority'),
  status('status'),
  category('category'),
  tags('tags'),
  dueDate('due_date'),
  project('project'),
  section('section'),
  assignee('assignee');

  const ConditionField(this.wire);
  final String wire;

  static ConditionField fromWire(String v) => values.firstWhere(
        (f) => f.wire == v,
        orElse: () => throw FormatException('unknown condition field "$v"'),
      );
}

enum ConditionOp {
  isOp('is'),
  isNot('is_not'),
  contains('contains'),
  before('before'),
  after('after'),
  isEmpty('empty'),
  notEmpty('not_empty');

  const ConditionOp(this.wire);
  final String wire;

  /// Whether the operator takes a value.
  bool get needsValue => this != isEmpty && this != notEmpty;

  static ConditionOp fromWire(String v) => values.firstWhere(
        (o) => o.wire == v,
        orElse: () => throw FormatException('unknown operator "$v"'),
      );
}

/// Which operators make sense for each field. The builder offers only these and
/// the validator rejects the rest.
const Map<ConditionField, Set<ConditionOp>> allowedOps = {
  ConditionField.priority: {ConditionOp.isOp, ConditionOp.isNot},
  ConditionField.status: {ConditionOp.isOp, ConditionOp.isNot},
  ConditionField.category: {
    ConditionOp.isOp,
    ConditionOp.isNot,
    ConditionOp.contains,
    ConditionOp.isEmpty,
    ConditionOp.notEmpty,
  },
  ConditionField.tags: {
    ConditionOp.contains,
    ConditionOp.isEmpty,
    ConditionOp.notEmpty,
  },
  ConditionField.dueDate: {
    ConditionOp.isOp,
    ConditionOp.before,
    ConditionOp.after,
    ConditionOp.isEmpty,
    ConditionOp.notEmpty,
  },
  ConditionField.project: {
    ConditionOp.isOp,
    ConditionOp.isNot,
    ConditionOp.isEmpty,
    ConditionOp.notEmpty,
  },
  ConditionField.section: {
    ConditionOp.isOp,
    ConditionOp.isNot,
    ConditionOp.isEmpty,
    ConditionOp.notEmpty,
  },
  ConditionField.assignee: {
    ConditionOp.isOp,
    ConditionOp.isNot,
    ConditionOp.isEmpty,
    ConditionOp.notEmpty,
  },
};

/// One condition on the task.
///
/// Values are strings: a priority or status `dbValue`, a tag or category text,
/// an id, or for a due date an ISO date, `today`, or a day offset such as `+3`
/// or `-1` from today.
final class AutomationCondition {
  const AutomationCondition({
    required this.field,
    required this.op,
    this.value = '',
  });

  final ConditionField field;
  final ConditionOp op;
  final String value;

  Map<String, Object?> toJson() =>
      {'field': field.wire, 'op': op.wire, 'value': value};

  static AutomationCondition fromJson(Map<String, Object?> json) =>
      AutomationCondition(
        field: ConditionField.fromWire(_str(json, 'field')),
        op: ConditionOp.fromWire(_str(json, 'op')),
        value: (json['value'] as String?) ?? '',
      );

  @override
  bool operator ==(Object other) =>
      other is AutomationCondition &&
      other.field == field &&
      other.op == op &&
      other.value == value;

  @override
  int get hashCode => Object.hash(field, op, value);
}

// -- actions ------------------------------------------------------------------

/// The seven actions of S-80.
enum ActionKind {
  changePriority('change_priority'),
  changeStatus('change_status'),
  addTag('add_tag'),
  sendNotification('send_notification'),
  createTask('create_task'),
  moveToSection('move_to_section'),
  archiveTask('archive_task');

  const ActionKind(this.wire);
  final String wire;

  /// Whether the action changes the task that triggered the rule (and so needs
  /// one).
  bool get targetsTask =>
      this == changePriority ||
      this == changeStatus ||
      this == addTag ||
      this == moveToSection ||
      this == archiveTask;

  static ActionKind fromWire(String v) => values.firstWhere(
        (k) => k.wire == v,
        orElse: () => throw FormatException('unknown action "$v"'),
      );
}

sealed class AutomationAction {
  const AutomationAction();

  ActionKind get kind;

  Map<String, Object?> toJson();

  static AutomationAction fromJson(Map<String, Object?> json) {
    switch (ActionKind.fromWire(_str(json, 'kind'))) {
      case ActionKind.changePriority:
        return ChangePriorityAction(Priority.fromDb(_str(json, 'priority')));
      case ActionKind.changeStatus:
        return ChangeStatusAction(TaskStatus.fromDb(_str(json, 'status')));
      case ActionKind.addTag:
        return AddTagAction(_str(json, 'tag'));
      case ActionKind.sendNotification:
        return SendNotificationAction((json['message'] as String?) ?? '');
      case ActionKind.createTask:
        return CreateTaskAction(
          title: _str(json, 'title'),
          priority: json['priority'] == null
              ? null
              : Priority.fromDb(json['priority']! as String),
          dueInDays: json['dueInDays'] as int?,
        );
      case ActionKind.moveToSection:
        return MoveToSectionAction(_str(json, 'sectionId'));
      case ActionKind.archiveTask:
        return const ArchiveTaskAction();
    }
  }
}

final class ChangePriorityAction extends AutomationAction {
  const ChangePriorityAction(this.priority);
  final Priority priority;

  @override
  ActionKind get kind => ActionKind.changePriority;

  @override
  Map<String, Object?> toJson() =>
      {'kind': kind.wire, 'priority': priority.dbValue};
}

final class ChangeStatusAction extends AutomationAction {
  const ChangeStatusAction(this.status);
  final TaskStatus status;

  @override
  ActionKind get kind => ActionKind.changeStatus;

  @override
  Map<String, Object?> toJson() =>
      {'kind': kind.wire, 'status': status.dbValue};
}

final class AddTagAction extends AutomationAction {
  const AddTagAction(this.tag);
  final String tag;

  @override
  ActionKind get kind => ActionKind.addTag;

  @override
  Map<String, Object?> toJson() => {'kind': kind.wire, 'tag': tag};
}

final class SendNotificationAction extends AutomationAction {
  const SendNotificationAction(this.message);

  /// Empty means the default "automation fired" text.
  final String message;

  @override
  ActionKind get kind => ActionKind.sendNotification;

  @override
  Map<String, Object?> toJson() => {'kind': kind.wire, 'message': message};
}

/// Creates a new task. It starts not started, in the source task's project,
/// and is due [dueInDays] days after the event day when set.
final class CreateTaskAction extends AutomationAction {
  const CreateTaskAction({required this.title, this.priority, this.dueInDays});

  final String title;
  final Priority? priority;
  final int? dueInDays;

  @override
  ActionKind get kind => ActionKind.createTask;

  @override
  Map<String, Object?> toJson() => {
        'kind': kind.wire,
        'title': title,
        'priority': priority?.dbValue,
        'dueInDays': dueInDays,
      };
}

final class MoveToSectionAction extends AutomationAction {
  const MoveToSectionAction(this.sectionId);
  final String sectionId;

  @override
  ActionKind get kind => ActionKind.moveToSection;

  @override
  Map<String, Object?> toJson() => {'kind': kind.wire, 'sectionId': sectionId};
}

final class ArchiveTaskAction extends AutomationAction {
  const ArchiveTaskAction();

  @override
  ActionKind get kind => ActionKind.archiveTask;

  @override
  Map<String, Object?> toJson() => {'kind': kind.wire};
}

// -- the rule -----------------------------------------------------------------

/// A rule. Run count, last run and health are **derived** from the log
/// (`automation_log.dart`), never stored on the rule.
final class AutomationRule {
  const AutomationRule({
    required this.id,
    required this.name,
    required this.trigger,
    required this.actions,
    this.conditions = const [],
    this.enabled = true,
    this.priority = 0,
  });

  final String id;
  final String name;
  final bool enabled;

  /// Lower runs first when several rules match one event.
  final int priority;
  final AutomationTrigger trigger;

  /// All must hold.
  final List<AutomationCondition> conditions;

  /// Run in order.
  final List<AutomationAction> actions;

  AutomationRule copyWith({
    String? name,
    bool? enabled,
    int? priority,
    AutomationTrigger? trigger,
    List<AutomationCondition>? conditions,
    List<AutomationAction>? actions,
  }) =>
      AutomationRule(
        id: id,
        name: name ?? this.name,
        enabled: enabled ?? this.enabled,
        priority: priority ?? this.priority,
        trigger: trigger ?? this.trigger,
        conditions: conditions ?? this.conditions,
        actions: actions ?? this.actions,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'enabled': enabled,
        'priority': priority,
        'trigger': trigger.toJson(),
        'conditions': [for (final c in conditions) c.toJson()],
        'actions': [for (final a in actions) a.toJson()],
      };

  static AutomationRule fromJson(Map<String, Object?> json) => AutomationRule(
        id: _str(json, 'id'),
        name: _str(json, 'name'),
        enabled: (json['enabled'] as bool?) ?? true,
        priority: (json['priority'] as int?) ?? 0,
        trigger: AutomationTrigger.fromJson(
          (json['trigger']! as Map).cast<String, Object?>(),
        ),
        conditions: [
          for (final c in (json['conditions'] as List<Object?>? ?? const []))
            AutomationCondition.fromJson((c! as Map).cast<String, Object?>()),
        ],
        actions: [
          for (final a in (json['actions'] as List<Object?>? ?? const []))
            AutomationAction.fromJson((a! as Map).cast<String, Object?>()),
        ],
      );

  /// Builds a rule from the old app's shape: one trigger, one action, params
  /// as JSON maps (`triggerValue` and `actionValue` already decoded).
  ///
  /// Unknown triggers or actions throw [FormatException] so an importer can
  /// report the rule instead of silently dropping it.
  static AutomationRule fromLegacy({
    required String id,
    required String name,
    required bool isActive,
    required String trigger,
    required Map<String, Object?> triggerParams,
    required String action,
    required Map<String, Object?> actionParams,
  }) {
    final AutomationTrigger t = switch (trigger) {
      'status_changed' => StatusChangedTrigger(
          from: _statusOrNull(triggerParams['fromStatus']),
          to: _statusOrNull(triggerParams['toStatus']),
        ),
      'due_date_reached' => const DueDateReachedTrigger(),
      'days_before_due' => DaysBeforeDueTrigger(
          days: (triggerParams['days'] as num?)?.toInt() ?? 1,
        ),
      'time_of_day' => TimeOfDayTrigger(
          minuteOfDay: _legacyMinute(triggerParams['time']),
        ),
      'task_completed' => const TaskCompletedTrigger(),
      'task_created' => const TaskCreatedTrigger(),
      _ => throw FormatException('unknown legacy trigger "$trigger"'),
    };
    final AutomationAction a = switch (action) {
      'change_priority' =>
        ChangePriorityAction(Priority.fromDb('${actionParams['priority']}')),
      'change_status' =>
        ChangeStatusAction(TaskStatus.fromDb('${actionParams['status']}')),
      'add_tag' => AddTagAction('${actionParams['tag'] ?? ''}'),
      'send_notification' =>
        SendNotificationAction('${actionParams['message'] ?? ''}'),
      'create_task' => CreateTaskAction(
          title: '${actionParams['title'] ?? actionParams['name'] ?? ''}',
        ),
      'move_to_section' =>
        MoveToSectionAction('${actionParams['sectionId'] ?? ''}'),
      'archive_task' => const ArchiveTaskAction(),
      _ => throw FormatException('unknown legacy action "$action"'),
    };
    return AutomationRule(
      id: id,
      name: name,
      enabled: isActive,
      trigger: t,
      actions: [a],
    );
  }
}

int _legacyMinute(Object? time) {
  if (time is String) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(time);
    if (m != null) {
      return int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
    }
  }
  return 9 * 60;
}

// -- the task and the events --------------------------------------------------

/// The slice of a task automation reads and writes.
final class RuleTask {
  const RuleTask({
    required this.id,
    required this.status,
    this.priority = Priority.medium,
    this.tags = const {},
    this.category,
    this.dueDate,
    this.projectId,
    this.sectionId,
    this.assignee,
    this.isArchived = false,
    this.title = '',
  });

  final String id;
  final String title;
  final TaskStatus status;
  final Priority priority;
  final Set<String> tags;
  final String? category;
  final LocalDate? dueDate;
  final String? projectId;
  final String? sectionId;
  final String? assignee;
  final bool isArchived;

  /// Whether the task is still work to do.
  bool get isOpen => !status.isClosed && !isArchived;

  RuleTask copyWith({
    TaskStatus? status,
    Priority? priority,
    Set<String>? tags,
    String? sectionId,
    bool? isArchived,
  }) =>
      RuleTask(
        id: id,
        title: title,
        status: status ?? this.status,
        priority: priority ?? this.priority,
        tags: tags ?? this.tags,
        category: category,
        dueDate: dueDate,
        projectId: projectId,
        sectionId: sectionId ?? this.sectionId,
        assignee: assignee,
        isArchived: isArchived ?? this.isArchived,
      );

  @override
  bool operator ==(Object other) =>
      other is RuleTask &&
      other.id == id &&
      other.title == title &&
      other.status == status &&
      other.priority == priority &&
      _setEq(other.tags, tags) &&
      other.category == category &&
      other.dueDate == dueDate &&
      other.projectId == projectId &&
      other.sectionId == sectionId &&
      other.assignee == assignee &&
      other.isArchived == isArchived;

  @override
  int get hashCode => Object.hash(
        id,
        title,
        status,
        priority,
        Object.hashAllUnordered(tags),
        category,
        dueDate,
        projectId,
        sectionId,
        assignee,
        isArchived,
      );
}

bool _setEq(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);

/// What happened.
enum EventKind {
  /// A task was created.
  taskCreated,

  /// A task's status changed (including to completed).
  statusChanged,

  /// A time window passed; carries the minutes covered.
  timeTick,

  /// A task is due today (found by the daily sweep).
  dueReached,

  /// A task is due in [AutomationEvent.daysBefore] days.
  dueSoon,
}

/// An event the engine evaluates rules against.
///
/// [eventKey] identifies the event across devices: two devices that evaluate
/// the same event produce the same key and so the same created-entity ids.
final class AutomationEvent {
  const AutomationEvent._({
    required this.kind,
    required this.eventKey,
    required this.today,
    this.task,
    this.oldStatus,
    this.fromMinute,
    this.toMinute,
    this.daysBefore,
    this.depth = 0,
    this.firedRuleIds = const {},
  });

  /// A task was created.
  factory AutomationEvent.taskCreated(
    RuleTask task, {
    required String eventKey,
    required LocalDate today,
  }) =>
      AutomationEvent._(
        kind: EventKind.taskCreated,
        eventKey: eventKey,
        today: today,
        task: task,
      );

  /// A task's status changed from [oldStatus] to `task.status`.
  factory AutomationEvent.statusChanged(
    RuleTask task, {
    required TaskStatus oldStatus,
    required String eventKey,
    required LocalDate today,
  }) =>
      AutomationEvent._(
        kind: EventKind.statusChanged,
        eventKey: eventKey,
        today: today,
        task: task,
        oldStatus: oldStatus,
      );

  /// Local time advanced from [fromMinute] (exclusive) to [toMinute]
  /// (inclusive) on [today]. A rule set for a minute inside the window fires
  /// even if the app was not running at that exact minute.
  factory AutomationEvent.timeTick({
    required LocalDate today,
    required int fromMinute,
    required int toMinute,
  }) =>
      AutomationEvent._(
        kind: EventKind.timeTick,
        eventKey: 'tick:$today:$fromMinute-$toMinute',
        today: today,
        fromMinute: fromMinute,
        toMinute: toMinute,
      );

  /// A task is due today.
  factory AutomationEvent.dueReached(RuleTask task,
          {required LocalDate today}) =>
      AutomationEvent._(
        kind: EventKind.dueReached,
        eventKey: 'due:${task.id}:$today',
        today: today,
        task: task,
      );

  /// A task is due in [days] days.
  factory AutomationEvent.dueSoon(
    RuleTask task, {
    required int days,
    required LocalDate today,
  }) =>
      AutomationEvent._(
        kind: EventKind.dueSoon,
        eventKey: 'soon:${task.id}:$days:${task.dueDate}',
        today: today,
        task: task,
        daysBefore: days,
      );

  final EventKind kind;
  final String eventKey;

  /// The user's local day.
  final LocalDate today;

  /// The task after the change. Null for a time tick.
  final RuleTask? task;
  final TaskStatus? oldStatus;
  final int? fromMinute;
  final int? toMinute;
  final int? daysBefore;

  /// How many rule actions deep this event is. A person's own change is 0; an
  /// event caused by a rule's action is its cause's depth plus one.
  final int depth;

  /// The rules already run in the chain that led here. A rule never runs twice
  /// in one chain.
  final Set<String> firedRuleIds;

  /// An event caused by a rule's action. [depth] is its cause's depth plus
  /// one and [firedRuleIds] the rules already run on the way here.
  factory AutomationEvent.cascade({
    required EventKind kind,
    required String eventKey,
    required LocalDate today,
    required RuleTask task,
    required int depth,
    required Set<String> firedRuleIds,
    TaskStatus? oldStatus,
  }) =>
      AutomationEvent._(
        kind: kind,
        eventKey: eventKey,
        today: today,
        task: task,
        oldStatus: oldStatus,
        depth: depth,
        firedRuleIds: firedRuleIds,
      );
}

// -- small decoding helpers ---------------------------------------------------

String _str(Map<String, Object?> json, String key) {
  final v = json[key];
  if (v is! String) throw FormatException('"$key" must be a string', json);
  return v;
}

int _int(Map<String, Object?> json, String key) {
  final v = json[key];
  if (v is! int) throw FormatException('"$key" must be an integer', json);
  return v;
}

TaskStatus? _statusOrNull(Object? v) =>
    v is String && v.isNotEmpty ? TaskStatus.fromDb(v) : null;
