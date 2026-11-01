/// Typed, tolerant readers for the thirteen legacy collections mapped in P0.
///
/// Field names and optionality come from `/home/user/taskflow/src/types/
/// index.ts` (`AppData` v2) and nothing else; a test compares every key in the
/// synthetic fixtures against that file when it is present, so a field cannot
/// be invented here without the suite noticing.
///
/// **Tolerant, not lax.** The old app is TypeScript with no runtime validation,
/// and rows written years ago by earlier app versions, CSV importers or demo
/// data may be missing a field the type calls required. A reader therefore
/// never throws on data:
///
/// * a missing or `null` field is `null` (or an empty list for array fields),
/// * a field of the wrong JSON type is `null` and recorded in [issues],
/// * keys the type does not declare are kept in [unknownKeys].
///
/// The mapper decides what an issue means (usually: skip the record and warn).
/// The unmodified decoded row stays available as [raw] because the import
/// ledger hashes the source record, not this model.
library;

/// Common to every legacy row.
abstract base class LegacyRecord {
  LegacyRecord._(this.raw, FieldReader reader, Set<String> known)
      : id = reader.string('id') ?? '',
        issues = reader.issues,
        unknownKeys = {
          for (final k in raw.keys)
            if (!known.contains(k)) k,
        };

  /// The row exactly as decoded from the file.
  final Map<String, Object?> raw;

  /// The row's `id`, or the empty string when missing or not a string.
  final String id;

  /// Wrong-typed fields found while reading, as `field: expected X, got Y`.
  final List<String> issues;

  /// Keys present in the row that the legacy type does not declare.
  final Set<String> unknownKeys;
}

/// Reads typed values out of a decoded JSON object, collecting type issues.
final class FieldReader {
  FieldReader(this.raw);

  final Map<String, Object?> raw;
  final List<String> issues = [];

  String? string(String key) {
    final v = raw[key];
    if (v == null) return null;
    if (v is String) return v;
    _bad(key, 'string', v);
    return null;
  }

  num? number(String key) {
    final v = raw[key];
    if (v == null) return null;
    if (v is num) return v;
    _bad(key, 'number', v);
    return null;
  }

  int? integer(String key) {
    final v = raw[key];
    if (v == null) return null;
    if (v is int) return v;
    if (v is double && v == v.truncateToDouble()) return v.toInt();
    _bad(key, 'integer', v);
    return null;
  }

  bool? boolean(String key) {
    final v = raw[key];
    if (v == null) return null;
    if (v is bool) return v;
    _bad(key, 'boolean', v);
    return null;
  }

  /// A list of strings. Non-string elements are dropped and reported once.
  List<String> stringList(String key) {
    final v = raw[key];
    if (v == null) return const [];
    if (v is! List<Object?>) {
      _bad(key, 'array', v);
      return const [];
    }
    final out = <String>[];
    var dropped = false;
    for (final e in v) {
      if (e is String) {
        out.add(e);
      } else {
        dropped = true;
      }
    }
    if (dropped) issues.add('$key: contains non-string elements');
    return out;
  }

  /// A list of integers (habit `targetDays`).
  List<int> intList(String key) {
    final v = raw[key];
    if (v == null) return const [];
    if (v is! List<Object?>) {
      _bad(key, 'array', v);
      return const [];
    }
    final out = <int>[];
    var dropped = false;
    for (final e in v) {
      if (e is int) {
        out.add(e);
      } else if (e is double && e == e.truncateToDouble()) {
        out.add(e.toInt());
      } else {
        dropped = true;
      }
    }
    if (dropped) issues.add('$key: contains non-integer elements');
    return out;
  }

  void _bad(String key, String expected, Object? got) {
    final kind = switch (got) {
      String() => 'string',
      num() => 'number',
      bool() => 'boolean',
      List<Object?>() => 'array',
      Map<String, Object?>() => 'object',
      _ => 'unknown',
    };
    issues.add('$key: expected $expected, got $kind');
  }
}

/// `Task`.
final class LegacyTask extends LegacyRecord {
  factory LegacyTask.fromJson(Map<String, Object?> json) {
    final r = FieldReader(json);
    return LegacyTask._(json, r);
  }

  LegacyTask._(Map<String, Object?> json, FieldReader r)
      : name = r.string('name'),
        description = r.string('description'),
        status = r.string('status'),
        priority = r.string('priority'),
        category = r.string('category'),
        assignee = r.string('assignee'),
        dueDate = r.string('dueDate'),
        tags = r.stringList('tags'),
        timeLogged = r.number('timeLogged'),
        timeEstimate = r.number('timeEstimate'),
        scheduledFor = r.string('scheduledFor'),
        notes = r.string('notes'),
        blockedBy = r.stringList('blockedBy'),
        sectionId = r.string('sectionId'),
        taskNumber = r.integer('taskNumber'),
        isPinned = r.boolean('isPinned'),
        color = r.string('color'),
        startDate = r.string('startDate'),
        coverEmoji = r.string('coverEmoji'),
        rating = r.number('rating'),
        storyPoints = r.number('storyPoints'),
        linkedGoalId = r.string('linkedGoalId'),
        linkedProjectId = r.string('linkedProjectId'),
        worldClockTz = r.string('worldClockTz'),
        voteCount = r.number('voteCount'),
        reminderAt = r.string('reminderAt'),
        createdAt = r.string('createdAt'),
        updatedAt = r.string('updatedAt'),
        super._(json, r, knownKeys);

  static const Set<String> knownKeys = {
    'id', 'name', 'description', 'status', 'priority', 'category',
    'assignee', 'dueDate', 'tags', 'timeLogged', 'timeEstimate',
    'scheduledFor', 'notes', 'blockedBy', 'sectionId', 'taskNumber',
    'isPinned', 'color', 'startDate', 'coverEmoji', 'rating', 'storyPoints',
    'linkedGoalId', 'linkedProjectId', 'worldClockTz', 'voteCount',
    'reminderAt', 'createdAt', 'updatedAt', //
  };

  final String? name;
  final String? description;
  final String? status;
  final String? priority;
  final String? category;
  final String? assignee;
  final String? dueDate;
  final List<String> tags;
  final num? timeLogged;
  final num? timeEstimate;
  final String? scheduledFor;
  final String? notes;
  final List<String> blockedBy;
  final String? sectionId;
  final int? taskNumber;
  final bool? isPinned;
  final String? color;
  final String? startDate;
  final String? coverEmoji;
  final num? rating;
  final num? storyPoints;
  final String? linkedGoalId;
  final String? linkedProjectId;
  final String? worldClockTz;
  final num? voteCount;
  final String? reminderAt;
  final String? createdAt;
  final String? updatedAt;
}

/// `RecurringTask`: a template, not a task.
final class LegacyRecurringTask extends LegacyRecord {
  factory LegacyRecurringTask.fromJson(Map<String, Object?> json) =>
      LegacyRecurringTask._(json, FieldReader(json));

  LegacyRecurringTask._(Map<String, Object?> json, FieldReader r)
      : name = r.string('name'),
        frequency = r.string('frequency'),
        interval = r.integer('interval'),
        firstDate = r.string('firstDate'),
        category = r.string('category'),
        priority = r.string('priority'),
        assignee = r.string('assignee'),
        isActive = r.boolean('isActive'),
        autoAdvance = r.boolean('autoAdvance'),
        createdAt = r.string('createdAt'),
        updatedAt = r.string('updatedAt'),
        super._(json, r, knownKeys);

  static const Set<String> knownKeys = {
    'id', 'name', 'frequency', 'interval', 'firstDate', 'category',
    'priority', 'assignee', 'isActive', 'autoAdvance', 'createdAt',
    'updatedAt', //
  };

  final String? name;
  final String? frequency;
  final int? interval;
  final String? firstDate;
  final String? category;
  final String? priority;
  final String? assignee;
  final bool? isActive;
  final bool? autoAdvance;
  final String? createdAt;
  final String? updatedAt;
}

/// `TaskScheduleEntry`: an override of one occurrence of a recurring task.
final class LegacyScheduleEntry extends LegacyRecord {
  factory LegacyScheduleEntry.fromJson(Map<String, Object?> json) =>
      LegacyScheduleEntry._(json, FieldReader(json));

  LegacyScheduleEntry._(Map<String, Object?> json, FieldReader r)
      : recurringId = r.string('recurringId'),
        occurrenceDate = r.string('occurrenceDate'),
        status = r.string('status'),
        overridePriority = r.string('overridePriority'),
        overrideAssignee = r.string('overrideAssignee'),
        overrideDate = r.string('overrideDate'),
        notes = r.string('notes'),
        createdAt = r.string('createdAt'),
        updatedAt = r.string('updatedAt'),
        super._(json, r, knownKeys);

  static const Set<String> knownKeys = {
    'id', 'recurringId', 'occurrenceDate', 'status', 'overridePriority',
    'overrideAssignee', 'overrideDate', 'notes', 'createdAt', 'updatedAt', //
  };

  final String? recurringId;
  final String? occurrenceDate;
  final String? status;
  final String? overridePriority;
  final String? overrideAssignee;
  final String? overrideDate;
  final String? notes;
  final String? createdAt;
  final String? updatedAt;
}

/// `Subtask`.
final class LegacySubtask extends LegacyRecord {
  factory LegacySubtask.fromJson(Map<String, Object?> json) =>
      LegacySubtask._(json, FieldReader(json));

  LegacySubtask._(Map<String, Object?> json, FieldReader r)
      : taskId = r.string('taskId'),
        name = r.string('name'),
        isDone = r.boolean('isDone'),
        sortOrder = r.number('sortOrder'),
        createdAt = r.string('createdAt'),
        updatedAt = r.string('updatedAt'),
        super._(json, r, knownKeys);

  static const Set<String> knownKeys = {
    'id', 'taskId', 'name', 'isDone', 'sortOrder', 'createdAt', 'updatedAt', //
  };

  final String? taskId;
  final String? name;
  final bool? isDone;
  final num? sortOrder;
  final String? createdAt;
  final String? updatedAt;
}

/// `Area`.
final class LegacyArea extends LegacyRecord {
  factory LegacyArea.fromJson(Map<String, Object?> json) =>
      LegacyArea._(json, FieldReader(json));

  LegacyArea._(Map<String, Object?> json, FieldReader r)
      : name = r.string('name'),
        color = r.string('color'),
        description = r.string('description'),
        createdAt = r.string('createdAt'),
        updatedAt = r.string('updatedAt'),
        super._(json, r, knownKeys);

  static const Set<String> knownKeys = {
    'id', 'name', 'color', 'description', 'createdAt', 'updatedAt', //
  };

  final String? name;
  final String? color;
  final String? description;
  final String? createdAt;
  final String? updatedAt;
}

/// `Project`.
final class LegacyProject extends LegacyRecord {
  factory LegacyProject.fromJson(Map<String, Object?> json) =>
      LegacyProject._(json, FieldReader(json));

  LegacyProject._(Map<String, Object?> json, FieldReader r)
      : areaId = r.string('areaId'),
        name = r.string('name'),
        color = r.string('color'),
        icon = r.string('icon'),
        description = r.string('description'),
        status = r.string('status'),
        createdAt = r.string('createdAt'),
        updatedAt = r.string('updatedAt'),
        super._(json, r, knownKeys);

  static const Set<String> knownKeys = {
    'id', 'areaId', 'name', 'color', 'icon', 'description', 'status',
    'createdAt', 'updatedAt', //
  };

  final String? areaId;
  final String? name;
  final String? color;
  final String? icon;
  final String? description;
  final String? status;
  final String? createdAt;
  final String? updatedAt;
}

/// `Habit`. `streak` and `longestStreak` are STORED values in the old app;
/// they are read only for the reconciliation comparison, never imported.
final class LegacyHabit extends LegacyRecord {
  factory LegacyHabit.fromJson(Map<String, Object?> json) =>
      LegacyHabit._(json, FieldReader(json));

  LegacyHabit._(Map<String, Object?> json, FieldReader r)
      : name = r.string('name'),
        description = r.string('description'),
        frequency = r.string('frequency'),
        targetDays = r.intList('targetDays'),
        color = r.string('color'),
        icon = r.string('icon'),
        streak = r.integer('streak'),
        longestStreak = r.integer('longestStreak'),
        isArchived = r.boolean('isArchived'),
        createdAt = r.string('createdAt'),
        updatedAt = r.string('updatedAt'),
        super._(json, r, knownKeys);

  static const Set<String> knownKeys = {
    'id', 'name', 'description', 'frequency', 'targetDays', 'color', 'icon',
    'streak', 'longestStreak', 'isArchived', 'createdAt', 'updatedAt', //
  };

  final String? name;
  final String? description;
  final String? frequency;

  /// 0 = Sunday ... 6 = Saturday.
  final List<int> targetDays;
  final String? color;
  final String? icon;
  final int? streak;
  final int? longestStreak;
  final bool? isArchived;
  final String? createdAt;
  final String? updatedAt;
}

/// `HabitCompletion`.
final class LegacyHabitCompletion extends LegacyRecord {
  factory LegacyHabitCompletion.fromJson(Map<String, Object?> json) =>
      LegacyHabitCompletion._(json, FieldReader(json));

  LegacyHabitCompletion._(Map<String, Object?> json, FieldReader r)
      : habitId = r.string('habitId'),
        date = r.string('date'),
        completedAt = r.string('completedAt'),
        super._(json, r, knownKeys);

  static const Set<String> knownKeys = {
    'id', 'habitId', 'date', 'completedAt', //
  };

  final String? habitId;
  final String? date;
  final String? completedAt;
}

/// `HabitSkipLog`.
final class LegacyHabitSkipLog extends LegacyRecord {
  factory LegacyHabitSkipLog.fromJson(Map<String, Object?> json) =>
      LegacyHabitSkipLog._(json, FieldReader(json));

  LegacyHabitSkipLog._(Map<String, Object?> json, FieldReader r)
      : habitId = r.string('habitId'),
        date = r.string('date'),
        reason = r.string('reason'),
        createdAt = r.string('createdAt'),
        super._(json, r, knownKeys);

  static const Set<String> knownKeys = {
    'id', 'habitId', 'date', 'reason', 'createdAt', //
  };

  final String? habitId;
  final String? date;
  final String? reason;
  final String? createdAt;
}

/// `FinanceAccount`. Money is a JS number in MAJOR units. `balance` is a
/// stored, possibly stale value used only for reconciliation.
final class LegacyFinanceAccount extends LegacyRecord {
  factory LegacyFinanceAccount.fromJson(Map<String, Object?> json) =>
      LegacyFinanceAccount._(json, FieldReader(json));

  LegacyFinanceAccount._(Map<String, Object?> json, FieldReader r)
      : name = r.string('name'),
        type = r.string('type'),
        balance = r.number('balance'),
        baseBalance = r.number('baseBalance'),
        color = r.string('color'),
        icon = r.string('icon'),
        createdAt = r.string('createdAt'),
        updatedAt = r.string('updatedAt'),
        super._(json, r, knownKeys);

  static const Set<String> knownKeys = {
    'id', 'name', 'type', 'balance', 'baseBalance', 'color', 'icon',
    'createdAt', 'updatedAt', //
  };

  final String? name;
  final String? type;
  final num? balance;
  final num? baseBalance;
  final String? color;
  final String? icon;
  final String? createdAt;
  final String? updatedAt;
}

/// `FinanceCategory`.
final class LegacyFinanceCategory extends LegacyRecord {
  factory LegacyFinanceCategory.fromJson(Map<String, Object?> json) =>
      LegacyFinanceCategory._(json, FieldReader(json));

  LegacyFinanceCategory._(Map<String, Object?> json, FieldReader r)
      : name = r.string('name'),
        type = r.string('type'),
        icon = r.string('icon'),
        color = r.string('color'),
        isDefault = r.boolean('isDefault'),
        createdAt = r.string('createdAt'),
        super._(json, r, knownKeys);

  static const Set<String> knownKeys = {
    'id', 'name', 'type', 'icon', 'color', 'isDefault', 'createdAt', //
  };

  final String? name;
  final String? type;
  final String? icon;
  final String? color;
  final bool? isDefault;
  final String? createdAt;
}

/// `FinanceTransaction`. `receiptImage` is a base64 data URL and can be large.
final class LegacyFinanceTransaction extends LegacyRecord {
  factory LegacyFinanceTransaction.fromJson(Map<String, Object?> json) =>
      LegacyFinanceTransaction._(json, FieldReader(json));

  LegacyFinanceTransaction._(Map<String, Object?> json, FieldReader r)
      : amount = r.number('amount'),
        type = r.string('type'),
        accountId = r.string('accountId'),
        categoryId = r.string('categoryId'),
        date = r.string('date'),
        description = r.string('description'),
        tags = r.stringList('tags'),
        receiptImage = r.string('receiptImage'),
        createdAt = r.string('createdAt'),
        updatedAt = r.string('updatedAt'),
        super._(json, r, knownKeys);

  static const Set<String> knownKeys = {
    'id', 'amount', 'type', 'accountId', 'categoryId', 'date', 'description',
    'tags', 'receiptImage', 'createdAt', 'updatedAt', //
  };

  final num? amount;
  final String? type;
  final String? accountId;
  final String? categoryId;
  final String? date;
  final String? description;
  final List<String> tags;
  final String? receiptImage;
  final String? createdAt;
  final String? updatedAt;
}

/// `FinanceTransfer`. Has no `updatedAt` in the old type.
final class LegacyFinanceTransfer extends LegacyRecord {
  factory LegacyFinanceTransfer.fromJson(Map<String, Object?> json) =>
      LegacyFinanceTransfer._(json, FieldReader(json));

  LegacyFinanceTransfer._(Map<String, Object?> json, FieldReader r)
      : fromAccountId = r.string('fromAccountId'),
        toAccountId = r.string('toAccountId'),
        amount = r.number('amount'),
        date = r.string('date'),
        description = r.string('description'),
        charges = r.number('charges'),
        chargesAccountId = r.string('chargesAccountId'),
        createdAt = r.string('createdAt'),
        super._(json, r, knownKeys);

  static const Set<String> knownKeys = {
    'id', 'fromAccountId', 'toAccountId', 'amount', 'date', 'description',
    'charges', 'chargesAccountId', 'createdAt', //
  };

  final String? fromAccountId;
  final String? toAccountId;
  final num? amount;
  final String? date;
  final String? description;
  final num? charges;
  final String? chargesAccountId;
  final String? createdAt;
}
