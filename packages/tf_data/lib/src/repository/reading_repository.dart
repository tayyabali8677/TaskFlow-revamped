/// The reading list (P5-T08, S-57).
///
/// An item is a Class 1 row; its tags are Class 5 memberships with the
/// deterministic id `readingItemTagId`. Nothing derived is stored: the queue
/// totals, the counts per status and whether the URL is usable are computed
/// here from the rows (`ReadingQueue`, `UrlCheck`).
///
/// **The URL is stored exactly as typed and may be invalid.** The database
/// accepts anything; [UrlCheck.of] says what is wrong with it so the screen
/// can flag it (SI S-57 Error) instead of refusing the item.
///
/// **Converting to a task** writes the task and the item's link to it in ONE
/// transaction, and is idempotent: converting an item whose task still exists
/// returns that task and writes nothing.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'notes_ids.dart';
import 'sync_context.dart';
import 'task_repository.dart';
import 'tombstones.dart';

/// The four states of a reading item (`reading_items.status`).
enum ReadingStatus {
  toRead('to_read'),
  reading('reading'),
  read('read'),
  abandoned('abandoned');

  const ReadingStatus(this.dbValue);
  final String dbValue;

  static ReadingStatus fromDb(String value) => values.firstWhere(
        (s) => s.dbValue == value,
        orElse: () =>
            throw ArgumentError.value(value, 'value', 'unknown reading status'),
      );

  /// Still on the list to be read (counts toward the queue time).
  bool get isOpen => this == toRead || this == reading;
}

/// Whether a reading item's URL can be opened.
enum UrlValidity {
  /// No URL at all: fine, the item is just a title.
  none,

  /// `http` or `https` with a host.
  valid,

  /// Looks like an address but has no scheme (`example.com/page`); the screen
  /// can offer to add `https://`.
  missingScheme,

  /// A scheme the app does not open from the list (`javascript:`, `file:`).
  unsupportedScheme,

  /// Not an address at all (spaces, no host).
  invalid,
}

/// Judges a stored URL string. Pure.
abstract final class UrlCheck {
  static const _opens = {'http', 'https', 'mailto'};

  static UrlValidity of(String? url) {
    final text = url?.trim() ?? '';
    if (text.isEmpty) return UrlValidity.none;
    if (RegExp(r'\s').hasMatch(text)) return UrlValidity.invalid;
    final uri = Uri.tryParse(text);
    if (uri == null) return UrlValidity.invalid;
    if (uri.hasScheme) {
      final scheme = uri.scheme.toLowerCase();
      if (scheme == 'mailto') {
        return uri.path.contains('@') ? UrlValidity.valid : UrlValidity.invalid;
      }
      if (!_opens.contains(scheme)) {
        // `localhost:3000` parses with the scheme `localhost`; a host and a
        // port with no `//` is a missing scheme, not a foreign one.
        return RegExp(r'^[\w.-]+:\d+(/|$)').hasMatch(text)
            ? UrlValidity.missingScheme
            : UrlValidity.unsupportedScheme;
      }
      return uri.host.isNotEmpty && _hostLooksReal(uri.host)
          ? UrlValidity.valid
          : UrlValidity.invalid;
    }
    // No scheme: `example.com/path` is an address that lacks one.
    final host = text.split(RegExp(r'[/?#]')).first;
    return _hostLooksReal(host) && host.contains('.')
        ? UrlValidity.missingScheme
        : UrlValidity.invalid;
  }

  static bool _hostLooksReal(String host) =>
      RegExp(r'^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?(:\d+)?$')
          .hasMatch(host) ||
      host.contains(':'); // an IPv6 literal

  /// [url] with `https://` put in front when that is all it lacks, else as is.
  static String? withScheme(String? url) {
    final text = url?.trim();
    if (text == null || text.isEmpty) return text;
    return of(text) == UrlValidity.missingScheme ? 'https://$text' : text;
  }
}

/// How much is left to read.
final class ReadingQueue {
  const ReadingQueue({
    required this.counts,
    required this.openItems,
    required this.estimatedMinutes,
    required this.unestimated,
  });

  /// Live items per status (all four keys present).
  final Map<ReadingStatus, int> counts;

  /// To-read plus reading.
  final int openItems;

  /// Total of the estimates of the open items.
  final int estimatedMinutes;

  /// Open items that have no estimate (so the total is a lower bound).
  final int unestimated;
}

/// What [ReadingRepository.convertToTask] did.
final class ReadingConversion {
  const ReadingConversion({required this.task, required this.created});

  final TaskRow task;

  /// False when the item already had a live task and nothing was written.
  final bool created;
}

/// Sort keys of [ReadingRepository.list].
enum ReadingSort { added, title, priority, estimate }

/// Reads and writes `reading_items` and `reading_item_tags`.
final class ReadingRepository {
  ReadingRepository(
    this._db,
    this._sync,
    this._tombstones,
    this._tasks, {
    this.beforeLink,
  });

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;
  final TaskRepository _tasks;

  /// Test seam: called inside [convertToTask]'s transaction after the task is
  /// written and before the item is linked to it. Throwing from it proves the
  /// whole conversion rolls back.
  final Future<void> Function()? beforeLink;

  // ── reads ───────────────────────────────────────────────────────────────

  Future<ReadingItemRow?> find(String id) => (_db.select(_db.readingItems)
        ..where((i) => i.id.equals(id) & i.deletedAt.isNull()))
      .getSingleOrNull();

  Future<List<ReadingItemRow>> list({
    ReadingStatus? status,
    Priority? priority,
    String? tagId,
    ReadingSort sort = ReadingSort.added,
    bool descending = true,
  }) =>
      _query(status, priority, tagId, sort, descending).get();

  Stream<List<ReadingItemRow>> watchList({
    ReadingStatus? status,
    Priority? priority,
    String? tagId,
    ReadingSort sort = ReadingSort.added,
    bool descending = true,
  }) =>
      _query(status, priority, tagId, sort, descending).watch();

  Selectable<ReadingItemRow> _query(
    ReadingStatus? status,
    Priority? priority,
    String? tagId,
    ReadingSort sort,
    bool descending,
  ) {
    final where = <String>['i.deleted_at IS NULL'];
    final vars = <Variable<Object>>[];
    if (status != null) {
      where.add('i.status = ?');
      vars.add(Variable<String>(status.dbValue));
    }
    if (priority != null) {
      where.add('i.priority = ?');
      vars.add(Variable<String>(priority.dbValue));
    }
    if (tagId != null) {
      where.add('i.id IN (SELECT reading_item_id FROM reading_item_tags '
          'WHERE tag_id = ? AND deleted_at IS NULL)');
      vars.add(Variable<String>(tagId));
    }
    final dir = descending ? 'DESC' : 'ASC';
    // Most urgent first when ascending: the rank order of `Priority`. Items
    // with no priority or no estimate sort last either way.
    final key = switch (sort) {
      ReadingSort.added => 'i.added_at $dir',
      ReadingSort.title => 'i.title COLLATE NOCASE $dir',
      ReadingSort.priority => 'i.priority IS NULL, CASE i.priority '
          "WHEN 'very_high' THEN 0 WHEN 'high' THEN 1 WHEN 'medium' THEN 2 "
          "WHEN 'low' THEN 3 ELSE 4 END ${descending ? 'ASC' : 'DESC'}",
      ReadingSort.estimate => 'i.est_minutes IS NULL, i.est_minutes $dir',
    };
    return _db.customSelect(
      'SELECT i.* FROM reading_items i WHERE ${where.join(' AND ')} '
      'ORDER BY $key, i.id',
      variables: vars,
      readsFrom: {_db.readingItems, _db.readingItemTags},
    ).map((row) => _db.readingItems.map(row.data));
  }

  /// Counts per status and the time left in the queue, derived.
  Future<ReadingQueue> queue() async {
    final rows = await _db.customSelect(
      'SELECT status, COUNT(*) AS n, COALESCE(SUM(est_minutes), 0) AS m, '
      'SUM(est_minutes IS NULL) AS u FROM reading_items '
      'WHERE deleted_at IS NULL GROUP BY status',
      readsFrom: {_db.readingItems},
    ).get();
    final counts = {for (final s in ReadingStatus.values) s: 0};
    var minutes = 0;
    var unestimated = 0;
    for (final r in rows) {
      final status = ReadingStatus.fromDb(r.read<String>('status'));
      counts[status] = r.read<int>('n');
      if (status.isOpen) {
        minutes += r.read<int>('m');
        unestimated += r.read<int>('u');
      }
    }
    return ReadingQueue(
      counts: counts,
      openItems: counts[ReadingStatus.toRead]! + counts[ReadingStatus.reading]!,
      estimatedMinutes: minutes,
      unestimated: unestimated,
    );
  }

  // ── writes ──────────────────────────────────────────────────────────────

  Future<ReadingItemRow> create({
    required String title,
    String? url,
    String? notes,
    ReadingStatus status = ReadingStatus.toRead,
    Priority? priority,
    int? estMinutes,
    Set<String> tagIds = const {},
  }) async {
    _checkTitle(title);
    _checkEstimate(estMinutes);
    return _db.transaction(() async {
      await _requireTags(tagIds);
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.readingItems).insert(
            ReadingItemsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              title: title.trim(),
              url: Value(_blankToNull(url)),
              notes: Value(notes),
              status: Value(status.dbValue),
              priority: Value(priority),
              estMinutes: Value(estMinutes),
              addedAt: _sync.nowMillis,
            ),
          );
      for (final tagId in tagIds) {
        await _ensureTag(id, tagId, stamp);
      }
      return (await find(id))!;
    });
  }

  Future<ReadingItemRow> update(
    String id, {
    Value<String> title = const Value.absent(),
    Value<String?> url = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<Priority?> priority = const Value.absent(),
    Value<int?> estMinutes = const Value.absent(),
  }) async {
    if (title.present) _checkTitle(title.value);
    if (estMinutes.present) _checkEstimate(estMinutes.value);
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Reading item $id does not exist or is deleted.');
      }
      final newTitle = title.present ? title.value.trim() : existing.title;
      final newUrl = url.present ? _blankToNull(url.value) : existing.url;
      final changed = newTitle != existing.title ||
          newUrl != existing.url ||
          (notes.present && notes.value != existing.notes) ||
          (priority.present && priority.value != existing.priority) ||
          (estMinutes.present && estMinutes.value != existing.estMinutes);
      if (!changed) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.readingItems)..where((i) => i.id.equals(id))).write(
        ReadingItemsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          title: title.present ? Value(newTitle) : const Value.absent(),
          url: url.present ? Value(newUrl) : const Value.absent(),
          notes: notes,
          priority: priority,
          estMinutes: estMinutes,
        ),
      );
      return (await find(id))!;
    });
  }

  /// Moves the item to [status], recording when ([status_changed_at], which is
  /// the finish date once the status is `read`). A rating belongs to a finished
  /// item: it is accepted only with [ReadingStatus.read] and cleared when the
  /// item leaves it. Setting the status it already has writes nothing (a
  /// rating given with `read` still updates).
  Future<ReadingItemRow> setStatus(
    String id,
    ReadingStatus status, {
    int? rating,
  }) async {
    if (rating != null && status != ReadingStatus.read) {
      throw ArgumentError.value(
          rating, 'rating', 'only an item that is read can be rated');
    }
    if (rating != null && (rating < 1 || rating > 5)) {
      throw ArgumentError.value(rating, 'rating', 'must be 1 to 5');
    }
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Reading item $id does not exist or is deleted.');
      }
      final same = existing.status == status.dbValue;
      final newRating = status == ReadingStatus.read
          ? (rating ?? (same ? existing.rating : null))
          : null;
      if (same && newRating == existing.rating) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.readingItems)..where((i) => i.id.equals(id))).write(
        ReadingItemsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          status: Value(status.dbValue),
          rating: Value(newRating),
          statusChangedAt: same ? const Value.absent() : Value(_sync.nowMillis),
        ),
      );
      return (await find(id))!;
    });
  }

  Future<ReadingItemRow> markRead(String id, {int? rating}) =>
      setStatus(id, ReadingStatus.read, rating: rating);

  /// Soft-deletes the item with its tag memberships.
  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('reading_items', id);

  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('reading_items', id, expectedHlc: expectedHlc);

  // ── convert to task ─────────────────────────────────────────────────────

  /// Makes a task from the item and links the item to it, in ONE transaction:
  /// a failure writes neither. If the item already has a live task, returns it
  /// and writes nothing. A task that was deleted since does not count: the item
  /// can be converted again.
  Future<ReadingConversion> convertToTask(
    String id, {
    String? projectId,
    LocalDate? dueDate,
  }) {
    return _db.transaction(() async {
      final item = await find(id);
      if (item == null) {
        throw StateError('Reading item $id does not exist or is deleted.');
      }
      final linked = item.convertedTaskId;
      if (linked != null) {
        final existing = await _tasks.find(linked);
        if (existing != null) {
          return ReadingConversion(task: existing, created: false);
        }
      }
      final notes = [
        if (item.url != null) item.url!,
        if (item.notes != null && item.notes!.isNotEmpty) item.notes!,
      ].join('\n\n');
      final task = await _tasks.create(
        title: item.title,
        notes: notes.isEmpty ? null : notes,
        projectId: projectId,
        dueDate: dueDate,
        priority: item.priority ?? Priority.medium,
        estimateMinutes: item.estMinutes,
      );
      await beforeLink?.call();
      final stamp = _sync.stamp();
      await (_db.update(_db.readingItems)..where((i) => i.id.equals(id))).write(
        ReadingItemsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          convertedTaskId: Value(task.id),
        ),
      );
      return ReadingConversion(task: task, created: true);
    });
  }

  // ── tags ────────────────────────────────────────────────────────────────

  Future<List<String>> tagIdsOf(String itemId) async {
    final rows = await (_db.select(_db.readingItemTags)
          ..where((t) => t.readingItemId.equals(itemId) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.tagId)]))
        .get();
    return [for (final r in rows) r.tagId];
  }

  Future<List<TagRow>> tagsOf(String itemId) async {
    final rows = await _db.customSelect(
      'SELECT t.* FROM tags t JOIN reading_item_tags m ON m.tag_id = t.id '
      'WHERE m.reading_item_id = ? AND m.deleted_at IS NULL '
      'AND t.deleted_at IS NULL ORDER BY t.name, t.id',
      variables: [Variable<String>(itemId)],
      readsFrom: {_db.tags, _db.readingItemTags},
    ).get();
    return [for (final r in rows) _db.tags.map(r.data)];
  }

  /// Makes the live tags of [itemId] exactly [tagIds], writing only the
  /// difference, in one transaction. Throws [ArgumentError] before writing if
  /// the item or a tag is missing or deleted.
  Future<void> setTags(String itemId, Set<String> tagIds) {
    return _db.transaction(() async {
      if (await find(itemId) == null) {
        throw ArgumentError.value(itemId, 'itemId', 'is not a live item');
      }
      await _requireTags(tagIds);
      final current = (await tagIdsOf(itemId)).toSet();
      final toAdd = tagIds.difference(current);
      final stamp = toAdd.isEmpty ? null : _sync.stamp();
      for (final tagId in toAdd) {
        await _ensureTag(itemId, tagId, stamp!);
      }
      for (final tagId in current.difference(tagIds)) {
        await _tombstones.softDelete(
            'reading_item_tags', readingItemTagId(itemId, tagId));
      }
    });
  }

  Future<void> addTag(String itemId, String tagId) async {
    final current = (await tagIdsOf(itemId)).toSet();
    if (current.contains(tagId)) return;
    await setTags(itemId, {...current, tagId});
  }

  Future<void> removeTag(String itemId, String tagId) async {
    final current = (await tagIdsOf(itemId)).toSet();
    if (!current.contains(tagId)) return;
    await setTags(itemId, current.difference({tagId}));
  }

  Future<void> _requireTags(Set<String> tagIds) async {
    if (tagIds.isEmpty) return;
    final live = await (_db.select(_db.tags)
          ..where((t) => t.id.isIn(tagIds) & t.deletedAt.isNull()))
        .get();
    final missing = tagIds.difference({for (final t in live) t.id});
    if (missing.isNotEmpty) {
      throw ArgumentError.value(
          missing.toList(), 'tagIds', 'are not live tags');
    }
  }

  Future<void> _ensureTag(String itemId, String tagId, Stamp stamp) async {
    final id = readingItemTagId(itemId, tagId);
    final existing = await (_db.select(_db.readingItemTags)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (existing == null) {
      await _db.into(_db.readingItemTags).insert(
            ReadingItemTagsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              readingItemId: itemId,
              tagId: tagId,
            ),
          );
    } else if (existing.deletedAt != null) {
      await (_db.update(_db.readingItemTags)..where((t) => t.id.equals(id)))
          .write(
        ReadingItemTagsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          deletedAt: const Value(null),
        ),
      );
    }
  }

  /// A blank string is no value; anything else is kept exactly as typed.
  static String? _blankToNull(String? s) =>
      s == null || s.trim().isEmpty ? null : s;

  static void _checkTitle(String title) {
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'cannot be blank');
    }
  }

  static void _checkEstimate(int? minutes) {
    if (minutes != null && minutes < 0) {
      throw ArgumentError.value(minutes, 'estMinutes', 'cannot be negative');
    }
  }
}
