/// The fold of award records into totals.
///
/// Every figure here is derived and none is stored. The fold is a function of
/// the **set** of records: arrival order, duplicates and the device that wrote
/// a record cannot change the result, which is what lets two devices merge by
/// union (`docs/specs/04-SYNC-READINESS.md` section 6.1).
library;

import '../value_objects/local_date.dart';
import 'award_record.dart';
import 'xp_rules.dart';

/// An immutable, deduplicated set of award records with derived totals.
final class AwardLedger {
  /// Builds a ledger. Records sharing an id collapse to one (the one with the
  /// greater [AwardRecord.compareContent]), so feeding the same fact twice, or
  /// the same event from two devices, changes nothing.
  factory AwardLedger(Iterable<AwardRecord> records) {
    final byId = <String, AwardRecord>{};
    for (final r in records) {
      final k = r.id.toString();
      final existing = byId[k];
      if (existing == null || r.compareContent(existing) > 0) byId[k] = r;
    }
    final all = byId.values.toList()
      ..sort((a, b) {
        final c = a.occurredAtMs.compareTo(b.occurredAtMs);
        return c != 0 ? c : a.id.toString().compareTo(b.id.toString());
      });
    return AwardLedger._(List.unmodifiable(all));
  }

  AwardLedger._(this.records) {
    final grants = <String, Map<int, AwardRecord>>{};
    final revokes = <String, Set<int>>{};
    for (final r in records) {
      if (r.isGrant) {
        (grants[r.key] ??= {})[r.ordinal] = r;
      } else {
        (revokes[r.key] ??= {}).add(r.ordinal);
      }
    }
    final eff = <String, AwardRecord>{};
    grants.forEach((key, byOrdinal) {
      final revoked = revokes[key]?.length ?? 0;
      if (byOrdinal.length > revoked) {
        final top = byOrdinal.keys.reduce((a, b) => a > b ? a : b);
        eff[key] = byOrdinal[top]!;
      }
    });
    _grantCounts = {for (final e in grants.entries) e.key: e.value.length};
    _revokeCounts = {for (final e in revokes.entries) e.key: e.value.length};
    _effectiveByKey = eff;
    final effList = eff.values.toList()
      ..sort((a, b) {
        final c = a.occurredAtMs.compareTo(b.occurredAtMs);
        return c != 0 ? c : a.id.toString().compareTo(b.id.toString());
      });
    effective = List.unmodifiable(effList);
  }

  /// An empty ledger.
  static final AwardLedger empty = AwardLedger(const []);

  /// Every distinct record, oldest first.
  final List<AwardRecord> records;

  /// The grants that are still in force, oldest first.
  late final List<AwardRecord> effective;

  late final Map<String, int> _grantCounts;
  late final Map<String, int> _revokeCounts;
  late final Map<String, AwardRecord> _effectiveByKey;

  /// A new ledger with [more] added. Adding records already present is a no-op.
  AwardLedger plus(Iterable<AwardRecord> more) =>
      AwardLedger([...records, ...more]);

  /// How many distinct grants exist for [key].
  int grantCount(String key) => _grantCounts[key] ?? 0;

  /// How many distinct revokes exist for [key].
  int revokeCount(String key) => _revokeCounts[key] ?? 0;

  /// Whether the award at [key] is currently in force.
  bool isEffective(String key) => _effectiveByKey.containsKey(key);

  /// The in-force grant for [key], if any.
  AwardRecord? effectiveFor(String key) => _effectiveByKey[key];

  /// Records of [kind] that are in force, oldest first.
  Iterable<AwardRecord> effectiveOf(AwardKind kind) =>
      effective.where((r) => r.kind == kind);

  /// How many in-force awards of [kind] happened on [on] (or ever).
  int countEffective(AwardKind kind, {LocalDate? on}) => effective
      .where((r) => r.kind == kind && (on == null || r.occurredOn == on))
      .length;

  /// XP gained, before any deduction.
  late final int xpEarned = effective
      .where((r) => !r.kind.isDeduction)
      .fold<int>(0, (s, r) => s + r.xp);

  /// XP lost to deductions.
  late final int xpDeducted = effective
      .where((r) => r.kind.isDeduction)
      .fold<int>(0, (s, r) => s + r.xp);

  /// The account XP total. Never negative.
  ///
  /// The old app clamped after every step, which makes the total depend on the
  /// order of events. This is `max(0, earned - deducted)`, which does not.
  late final int totalXp = xpEarned - xpDeducted < 0
      ? 0
      : xpEarned - xpDeducted;

  /// The account level.
  late final int level = xpToLevel(totalXp);

  /// Level, XP in the level and what it costs.
  late final LevelProgress progress = xpProgress(totalXp);

  /// Stat XP per stat (zero for stats with none).
  late final Map<RpgStat, int> statTotals = _statTotals();

  Map<RpgStat, int> _statTotals() {
    final totals = {for (final s in RpgStat.values) s: 0};
    for (final r in effective) {
      final s = r.stat;
      if (s != null) totals[s] = totals[s]! + r.statXp;
    }
    return Map.unmodifiable(totals);
  }

  /// Stat XP for one stat.
  int statXp(RpgStat stat) => statTotals[stat]!;

  /// The level of one stat.
  int statLevelOf(RpgStat stat) => statLevel(statXp(stat));

  /// XP gained (not deducted) on one day.
  int xpEarnedOn(LocalDate day) => xpEarnedBetween(day, day);

  /// XP gained (not deducted) in [start]..[end] inclusive. Seasons count gains
  /// only, as the old `bumpActiveSeason` ignored negative amounts.
  int xpEarnedBetween(LocalDate start, LocalDate end) {
    var sum = 0;
    for (final r in effective) {
      if (r.kind.isDeduction) continue;
      if (r.occurredOn.isBetween(start, end)) sum += r.xp;
    }
    return sum;
  }

  /// The account XP total counting only records on or before [day]. Used to
  /// read what level someone was on at a past date.
  int totalXpThrough(LocalDate day) {
    var earned = 0;
    var deducted = 0;
    for (final r in effective) {
      if (r.occurredOn.isAfter(day)) continue;
      if (r.kind.isDeduction) {
        deducted += r.xp;
      } else {
        earned += r.xp;
      }
    }
    final t = earned - deducted;
    return t < 0 ? 0 : t;
  }

  /// Streak shields in hand: granted minus used, never below zero.
  int get shields {
    final n =
        countEffective(AwardKind.shieldGranted) -
        countEffective(AwardKind.shieldUsed);
    return n < 0 ? 0 : n;
  }

  /// The most recent in-force awards, newest first, for the XP history log.
  List<AwardRecord> recent(int limit) {
    final xpRecords = effective.where((r) => !r.kind.isMarker).toList();
    final out = xpRecords.reversed.take(limit).toList();
    return out;
  }
}
