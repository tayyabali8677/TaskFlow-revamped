/// The award record: one append-only fact about XP, with a deterministic id.
///
/// ### Why a record and not a counter
///
/// The old app kept `settings.xp`, `level`, `comboCount` and per-stat XP as
/// stored totals. Two devices each adding to a total lose one update, and a
/// total cannot be audited. Here nothing but facts is kept: a record says "this
/// task completion was worth 10 XP and 4 discipline", and every total, level,
/// streak and season figure is folded from the records
/// (`docs/specs/04-SYNC-READINESS.md` section 6, class 2 and class 3).
///
/// ### Deterministic ids
///
/// The id is `uuidv5(xp_events namespace, "source_kind|source_id|award_kind|
/// direction|ordinal")`. Two devices that award the same event independently
/// compute the same id, so the merge sees one row.
///
/// ### Un-doing
///
/// A record is never edited or deleted. Un-completing a task writes a
/// **revoke** record with the same key and the same ordinal. Completing it
/// again writes the next **grant** (ordinal + 1). The award is effective while
/// there are more grants than revokes for the key, so complete, un-complete,
/// complete nets exactly one award and every merge order agrees.
library;

import '../sync/namespace_root.dart';
import '../sync/uuid.dart';
import '../value_objects/local_date.dart';
import 'xp_rules.dart';

/// What an award is for. [wire] is the stable string in ids and storage.
enum AwardKind {
  taskComplete('task_complete', XpTable.taskComplete),
  habitComplete('habit_complete', XpTable.habitComplete),
  routineStep('routine_step', XpTable.routineStep),
  streakDay('streak_day', XpTable.streakDay),
  streak7('streak_7', XpTable.streak7),
  streak30('streak_30', XpTable.streak30),
  streak100('streak_100', XpTable.streak100),
  sprintComplete('sprint_complete', XpTable.sprintComplete),
  goalKrProgress('goal_kr_progress', XpTable.goalKrProgress),
  focusSession('focus_session', XpTable.focusSession),
  focus1h('focus_1h', XpTable.focus1h),
  dailyLogin('daily_login', XpTable.dailyLogin),
  weeklyChallenge('weekly_challenge', XpTable.weeklyChallenge),
  combo5('combo_5', XpTable.combo5),
  combo10('combo_10', XpTable.combo10),
  badgeEarned('badge_earned', XpTable.badgeEarned),
  cardEarned('card_earned', XpTable.cardEarned),
  programCheckIn('program_check_in', XpTable.programCheckIn),

  /// Hard mode XP loss. [xp] is a magnitude that is subtracted.
  hardModePenalty('hardmode_penalty', XpTable.hardModePenalty),

  /// One life lost on a missed day. Carries no XP.
  lifeLost('life_lost', 0),

  /// Hard mode switched on. Carries no XP.
  hardModeOn('hardmode_on', 0),

  /// Hard mode switched off. Carries no XP.
  hardModeOff('hardmode_off', 0),

  /// A streak shield gained. Carries no XP.
  shieldGranted('shield_granted', 0),

  /// A streak shield spent. Carries no XP.
  shieldUsed('shield_used', 0);

  const AwardKind(this.wire, this.defaultXp);

  /// Stable string in ids and storage. Never derive it from [name].
  final String wire;

  /// The old `XP_TABLE` value for this kind.
  final int defaultXp;

  /// Whether this kind subtracts its amount.
  bool get isDeduction => this == hardModePenalty;

  /// Whether this kind is a state marker rather than XP.
  bool get isMarker =>
      this == lifeLost ||
      this == hardModeOn ||
      this == hardModeOff ||
      this == shieldGranted ||
      this == shieldUsed;

  static AwardKind? tryFromWire(String? value) {
    for (final k in values) {
      if (k.wire == value) return k;
    }
    return null;
  }
}

/// Whether a record gives an award or takes it back.
enum AwardDirection {
  grant('grant'),
  revoke('revoke');

  const AwardDirection(this.wire);
  final String wire;
}

/// The namespace every award id descends from.
final Uuid awardNamespace = Uuid.v5(taskflowRootNamespace, 'xp_events');

const String _sep = '|';

String _checked(String part, String what) {
  if (part.isEmpty) {
    throw ArgumentError.value(part, what, 'must not be empty');
  }
  if (part.contains(_sep)) {
    throw ArgumentError.value(part, what, 'must not contain "$_sep"');
  }
  return part;
}

/// The key of one award: which event, for which source, of which kind.
///
/// The key is what makes an award idempotent: there is at most one effective
/// award per key.
String awardKey(AwardKind kind, String sourceKind, String sourceId) =>
    '${_checked(sourceKind, 'sourceKind')}$_sep'
    '${_checked(sourceId, 'sourceId')}$_sep${kind.wire}';

/// The deterministic id of one record.
Uuid awardId(String key, AwardDirection direction, int ordinal) =>
    Uuid.v5(awardNamespace, '$key$_sep${direction.wire}$_sep$ordinal');

/// One immutable award fact.
final class AwardRecord {
  AwardRecord({
    required this.kind,
    required this.sourceKind,
    required this.sourceId,
    required this.occurredOn,
    required this.occurredAtMs,
    this.direction = AwardDirection.grant,
    this.ordinal = 0,
    int? xp,
    this.stat,
    this.statXp = 0,
  })  : xp = xp ?? kind.defaultXp,
        key = awardKey(kind, sourceKind, sourceId),
        id = awardId(awardKey(kind, sourceKind, sourceId), direction, ordinal) {
    if (this.xp < 0) throw ArgumentError.value(this.xp, 'xp', 'must be >= 0');
    if (statXp < 0) {
      throw ArgumentError.value(statXp, 'statXp', 'must be >= 0');
    }
    if (ordinal < 0) {
      throw ArgumentError.value(ordinal, 'ordinal', 'must be >= 0');
    }
    if (statXp > 0 && stat == null) {
      throw ArgumentError('statXp needs a stat');
    }
  }

  /// The deterministic id.
  final Uuid id;
  final String key;
  final AwardKind kind;
  final AwardDirection direction;

  /// Which grant or revoke of this key this is, from 0.
  final int ordinal;

  /// What the award was for, for example `task`, `habit`, `badge`.
  final String sourceKind;
  final String sourceId;

  /// Account XP. A magnitude; [AwardKind.isDeduction] decides the sign.
  final int xp;

  /// The stat that gains [statXp], if any.
  final RpgStat? stat;
  final int statXp;

  /// The user's local calendar day of the event. Season, daily and streak
  /// figures group by this.
  final LocalDate occurredOn;

  /// The instant of the event, milliseconds since the Unix epoch (UTC). Used
  /// only for ordering and for hard-mode state, never for grouping by day.
  final int occurredAtMs;

  bool get isGrant => direction == AwardDirection.grant;

  /// A total order used to pick one record when two share an id, so merging
  /// is independent of arrival order.
  int compareContent(AwardRecord other) {
    var c = occurredAtMs.compareTo(other.occurredAtMs);
    if (c != 0) return c;
    c = xp.compareTo(other.xp);
    if (c != 0) return c;
    c = statXp.compareTo(other.statXp);
    if (c != 0) return c;
    c = (stat?.index ?? -1).compareTo(other.stat?.index ?? -1);
    if (c != 0) return c;
    return occurredOn.compareTo(other.occurredOn);
  }

  /// This record's revoke, written when the award is taken back.
  AwardRecord revokedBy({required LocalDate on, required int atMs}) =>
      AwardRecord(
        kind: kind,
        sourceKind: sourceKind,
        sourceId: sourceId,
        occurredOn: on,
        occurredAtMs: atMs,
        direction: AwardDirection.revoke,
        ordinal: ordinal,
        xp: xp,
        stat: stat,
        statXp: statXp,
      );

  @override
  bool operator ==(Object other) =>
      other is AwardRecord &&
      other.id == id &&
      other.xp == xp &&
      other.stat == stat &&
      other.statXp == statXp &&
      other.occurredOn == occurredOn &&
      other.occurredAtMs == occurredAtMs;

  @override
  int get hashCode =>
      Object.hash(id, xp, stat, statXp, occurredOn, occurredAtMs);

  @override
  String toString() =>
      'AwardRecord($key ${direction.wire}#$ordinal xp=$xp ${stat?.name ?? '-'}'
      '+$statXp on $occurredOn)';
}
