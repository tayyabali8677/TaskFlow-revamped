/// The celebration queue (S-75, C-52, C-69).
///
/// One task completion can cause XP, a level up, a badge and a card at once,
/// so the order is designed, not left to chance:
///
/// 1. level up, 2. season ended, 3. badge, 4. card, 5. challenge completed,
/// 6. streak milestone, 7. combo milestone, 8. plain XP.
///
/// (The plan's order is level-up, badge, card, streak, combo, xp. Season ended
/// and challenge completed are placed beside their nearest neighbours.)
///
/// The queue is an immutable value with no clock inside: every call that
/// depends on time takes `now`. It **never blocks**: each visible celebration
/// expires after a fixed time whatever the UI does, so a UI that fails to
/// dismiss cannot trap the user. It honours the settings switch (`enabled`),
/// and events that came from sync never celebrate (a phone must not show 30
/// celebrations after its first sync).
library;

import 'award_ledger.dart';
import 'award_record.dart';

/// What was achieved. The declaration order is the priority order.
enum CelebrationKind {
  levelUp,
  seasonEnded,
  badge,
  card,
  challenge,
  streak,
  combo,
  xp,
}

/// One thing to celebrate.
final class CelebrationEvent {
  const CelebrationEvent({
    required this.kind,
    required this.key,
    this.amount = 0,
    this.label = '',
  });

  final CelebrationKind kind;

  /// Identity for de-duplication, for example `badge:streak_7`.
  final String key;

  /// XP gained, level reached, streak days or combo count, by kind.
  final int amount;

  /// A badge or card key, a rank name, or other detail the UI renders.
  final String label;

  @override
  bool operator ==(Object other) =>
      other is CelebrationEvent &&
      other.kind == kind &&
      other.key == key &&
      other.amount == amount &&
      other.label == label;

  @override
  int get hashCode => Object.hash(kind, key, amount, label);

  @override
  String toString() => 'CelebrationEvent(${kind.name} $key $amount $label)';
}

final class _Entry {
  const _Entry(this.event, this.seq, [this.shownAtMs]);

  final CelebrationEvent event;
  final int seq;
  final int? shownAtMs;

  _Entry shown(int atMs) => _Entry(event, seq, atMs);
}

int _byPriority(_Entry a, _Entry b) {
  final c = a.event.kind.index.compareTo(b.event.kind.index);
  return c != 0 ? c : a.seq.compareTo(b.seq);
}

/// The queue of celebrations waiting for, and on, the screen.
final class CelebrationQueue {
  CelebrationQueue({
    this.enabled = true,
    this.maxVisible = 1,
    this.visibleFor = const Duration(milliseconds: 4000),
    this.maxPending = 12,
  })  : _visible = const [],
        _pending = const [],
        _nextSeq = 0;

  const CelebrationQueue._(
    this.enabled,
    this.maxVisible,
    this.visibleFor,
    this.maxPending,
    this._visible,
    this._pending,
    this._nextSeq,
  );

  /// The settings switch. When false, nothing is ever shown.
  final bool enabled;

  /// How many celebrations may be on screen at once.
  final int maxVisible;

  /// How long each stays before it dismisses itself.
  final Duration visibleFor;

  /// How many may wait. Beyond this the lowest priority waiting ones are
  /// dropped.
  final int maxPending;

  final List<_Entry> _visible;
  final List<_Entry> _pending;
  final int _nextSeq;

  /// On screen now, highest priority first.
  List<CelebrationEvent> get visible =>
      List.unmodifiable(_visible.map((e) => e.event));

  /// Waiting, in the order they will be shown.
  List<CelebrationEvent> get pending => List.unmodifiable(
        (_pending.toList()..sort(_byPriority)).map((e) => e.event),
      );

  bool get isIdle => _visible.isEmpty && _pending.isEmpty;

  /// When the first visible celebration will dismiss itself, or null.
  DateTime? get nextExpiry {
    int? best;
    for (final e in _visible) {
      final t = e.shownAtMs! + visibleFor.inMilliseconds;
      if (best == null || t < best) best = t;
    }
    return best == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(best, isUtc: true);
  }

  CelebrationQueue _with({
    List<_Entry>? visible,
    List<_Entry>? pending,
    int? nextSeq,
  }) =>
      CelebrationQueue._(
        enabled,
        maxVisible,
        visibleFor,
        maxPending,
        visible ?? _visible,
        pending ?? _pending,
        nextSeq ?? _nextSeq,
      );

  /// A copy with the settings switch changed. Turning it off clears the queue.
  CelebrationQueue withEnabled(bool value) => value == enabled
      ? this
      : CelebrationQueue._(
          value,
          maxVisible,
          visibleFor,
          maxPending,
          value ? _visible : const [],
          value ? _pending : const [],
          _nextSeq,
        );

  /// Adds [events]. Events from sync ([fromSync]) and every event while
  /// celebrations are disabled are dropped.
  ///
  /// Coalescing, so a burst reads as a few celebrations and not a flood:
  /// - an event with a key already visible or waiting is dropped;
  /// - XP events merge into one waiting XP event with the summed amount;
  /// - level-ups merge into one carrying the highest level;
  /// - combo events keep the highest count.
  CelebrationQueue enqueue(
    Iterable<CelebrationEvent> events, {
    required DateTime now,
    bool fromSync = false,
  }) {
    if (!enabled || fromSync) return this;
    var pending = [..._pending];
    var seq = _nextSeq;
    final seen = {
      for (final e in _visible) e.event.key,
      for (final e in pending) e.event.key,
    };
    for (final ev in events) {
      if (ev.kind == CelebrationKind.xp && ev.amount <= 0) continue;
      final merged = _coalesce(pending, ev);
      if (merged != null) {
        pending = merged;
        continue;
      }
      // Plain XP is never a duplicate: more XP after the last toast is news.
      if (ev.kind != CelebrationKind.xp && seen.contains(ev.key)) continue;
      seen.add(ev.key);
      pending.add(_Entry(ev, seq++));
    }
    if (pending.length > maxPending) {
      pending.sort(_byPriority);
      pending = pending.sublist(0, maxPending);
    }
    return _promote(_with(pending: pending, nextSeq: seq), now);
  }

  List<_Entry>? _coalesce(List<_Entry> pending, CelebrationEvent ev) {
    int mergeInto(bool Function(CelebrationEvent) match) =>
        pending.indexWhere((e) => match(e.event));
    switch (ev.kind) {
      case CelebrationKind.xp:
        final i = mergeInto((e) => e.kind == CelebrationKind.xp);
        if (i < 0) return null;
        final old = pending[i];
        return [...pending]..[i] = _Entry(
            CelebrationEvent(
              kind: CelebrationKind.xp,
              key: old.event.key,
              amount: old.event.amount + ev.amount,
            ),
            old.seq,
          );
      case CelebrationKind.levelUp:
      case CelebrationKind.combo:
        final i = mergeInto((e) => e.kind == ev.kind);
        if (i < 0) return null;
        final old = pending[i];
        if (ev.amount <= old.event.amount) return pending;
        return [...pending]..[i] = _Entry(ev, old.seq);
      default:
        return null;
    }
  }

  /// Dismisses anything that has been visible for [visibleFor] and promotes
  /// waiting celebrations into the free slots. Call it from a timer or each
  /// frame; it is cheap.
  CelebrationQueue tick(DateTime now) {
    final nowMs = now.millisecondsSinceEpoch;
    final keep = [
      for (final e in _visible)
        if (nowMs - e.shownAtMs! < visibleFor.inMilliseconds) e,
    ];
    return _promote(_with(visible: keep), now);
  }

  /// The user dismissed the celebration with [key].
  CelebrationQueue dismiss(String key, DateTime now) => _promote(
        _with(visible: [
          for (final e in _visible)
            if (e.event.key != key) e,
        ]),
        now,
      );

  /// Drops everything, visible and waiting.
  CelebrationQueue clear() => _with(visible: const [], pending: const []);

  CelebrationQueue _promote(CelebrationQueue q, DateTime now) {
    if (!q.enabled) return q;
    final visible = [...q._visible];
    final pending = [...q._pending]..sort(_byPriority);
    final nowMs = now.millisecondsSinceEpoch;
    while (visible.length < q.maxVisible && pending.isNotEmpty) {
      visible.add(pending.removeAt(0).shown(nowMs));
    }
    visible.sort(_byPriority);
    return q._with(visible: visible, pending: pending);
  }
}

/// Builds celebration events from what an award pass changed.
abstract final class CelebrationFactory {
  /// The events for the awards in [newRecords], given the ledger [before] and
  /// [after] them and what [settle] unlocked.
  static List<CelebrationEvent> fromAwards({
    required AwardLedger before,
    required AwardLedger after,
    required Iterable<AwardRecord> newRecords,
    Iterable<String> newBadges = const [],
    Iterable<String> newCards = const [],
  }) =>
      fromOutcome(
        levelBefore: before.level,
        levelAfter: after.level,
        newRecords: newRecords,
        newBadges: newBadges,
        newCards: newCards,
      );

  /// [fromAwards] for a caller that has the two levels but not the ledgers (the
  /// award pipeline's outcome).
  static List<CelebrationEvent> fromOutcome({
    required int levelBefore,
    required int levelAfter,
    required Iterable<AwardRecord> newRecords,
    Iterable<String> newBadges = const [],
    Iterable<String> newCards = const [],
  }) {
    final out = <CelebrationEvent>[];
    if (levelAfter > levelBefore) {
      out.add(
        CelebrationEvent(
          kind: CelebrationKind.levelUp,
          key: 'level:$levelAfter',
          amount: levelAfter,
        ),
      );
    }
    for (final b in newBadges) {
      out.add(
        CelebrationEvent(
          kind: CelebrationKind.badge,
          key: 'badge:$b',
          label: b,
        ),
      );
    }
    for (final c in newCards) {
      out.add(
        CelebrationEvent(kind: CelebrationKind.card, key: 'card:$c', label: c),
      );
    }
    var xp = 0;
    for (final r in newRecords) {
      if (!r.isGrant) continue;
      switch (r.kind) {
        case AwardKind.weeklyChallenge:
          out.add(
            CelebrationEvent(
              kind: CelebrationKind.challenge,
              key: 'challenge:${r.sourceId}',
              label: r.sourceId,
            ),
          );
        case AwardKind.streak7:
        case AwardKind.streak30:
        case AwardKind.streak100:
          final days = switch (r.kind) {
            AwardKind.streak7 => 7,
            AwardKind.streak30 => 30,
            _ => 100,
          };
          out.add(
            CelebrationEvent(
              kind: CelebrationKind.streak,
              key: 'streak:${r.sourceId}:$days',
              amount: days,
            ),
          );
        case AwardKind.combo5:
        case AwardKind.combo10:
          final n = r.kind == AwardKind.combo5 ? 5 : 10;
          out.add(
            CelebrationEvent(
              kind: CelebrationKind.combo,
              key: 'combo:${r.occurredOn}:$n',
              amount: n,
            ),
          );
        default:
          break;
      }
      if (!r.kind.isDeduction && !r.kind.isMarker) xp += r.xp;
    }
    if (xp > 0) {
      out.add(
        CelebrationEvent(kind: CelebrationKind.xp, key: 'xp', amount: xp),
      );
    }
    return out;
  }

  /// The event for a season that has just closed with [rankLabel].
  static CelebrationEvent seasonEnded(int number, String rankLabel) =>
      CelebrationEvent(
        kind: CelebrationKind.seasonEnded,
        key: 'season:$number',
        amount: number,
        label: rankLabel,
      );
}
