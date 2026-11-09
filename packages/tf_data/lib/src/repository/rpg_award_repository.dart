/// The RPG record: award rows, badges, cards, the profile, and the character
/// state folded from them (P7-T18).
///
/// **Append-only facts, derived state.** `xp_events` rows are written once with
/// the tf_domain `AwardRecord.id` (a uuidv5 of source, kind, direction and
/// ordinal) and never edited or deleted: the database refuses an UPDATE of any
/// column, a DELETE-by-tombstone and an `INSERT OR REPLACE` / upsert (the
/// `tf_append_*` guards), so every write here is a PLAIN insert that first
/// looks for the id. Un-doing an award writes a revoke; the same award again
/// writes the next grant. Total XP, level, the five stat levels, shields, the
/// combo, the hard-mode state, the clean-day streak and every season figure are
/// folded from the rows by tf_domain's `AwardLedger` ([characterState]) and are
/// never stored.
///
/// Badges and cards are Class 2 rows with natural keys (`badges`, `rpg_cards`):
/// earned once for ever, the same on every device. The XP a badge or card paid
/// is its own `xp_events` row (source `badge` / `card`).
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'p7_ids.dart';
import 'sync_context.dart';

/// Everything the character screen reads, folded from the stored facts.
final class CharacterState {
  const CharacterState({
    required this.ledger,
    required this.hardMode,
    required this.badges,
    required this.cards,
    required this.profile,
    required this.today,
  });

  final AwardLedger ledger;
  final HardModeState hardMode;

  /// The keys of the badges earned.
  final Set<String> badges;

  /// The keys of the cards unlocked.
  final Set<String> cards;

  /// The stored identity, or null before the person has named the character.
  final RpgProfileRow? profile;

  final LocalDate today;

  int get totalXp => ledger.totalXp;
  int get level => ledger.level;
  LevelProgress get progress => ledger.progress;
  int statXp(RpgStat s) => ledger.statXp(s);
  int statLevelOf(RpgStat s) => ledger.statLevelOf(s);
  int get shields => ledger.shields;

  /// Task completions in force today (the combo).
  int get combo => AwardEngine.comboCount(ledger, today);

  /// Lives left in hard mode (the starting lives while it is off).
  int get lives => hardMode.lives;

  /// The clean-day streak of hard mode.
  int get cleanDayStreak => hardMode.cleanDayStreak;
}

/// Reads and writes `xp_events`, `badges`, `rpg_cards` and `rpg_profiles`.
final class RpgAwardRepository {
  RpgAwardRepository(this._db, this._sync);

  final TaskFlowDatabase _db;
  final SyncContext _sync;

  // ── awards ──────────────────────────────────────────────────────────────

  AwardRecord? _record(XpEventRow r) {
    final kind = AwardKind.tryFromWire(r.kind);
    if (kind == null) return null; // written by a newer build: ignored here
    return AwardRecord(
      kind: kind,
      sourceKind: r.sourceKind,
      sourceId: r.sourceId,
      occurredOn: r.occurredOn,
      occurredAtMs: r.occurredAtMs,
      direction: r.direction == 'revoke'
          ? AwardDirection.revoke
          : AwardDirection.grant,
      ordinal: r.ordinal,
      xp: r.xp,
      stat: RpgStat.tryFromDb(r.stat),
      statXp: r.statXp,
    );
  }

  /// Every stored award as a ledger. The fold is a function of the SET of
  /// rows, so the order they arrived in, duplicates and the device that wrote
  /// them change nothing.
  Future<AwardLedger> ledger() async {
    final rows = await (_db.select(_db.xpEvents)
          ..where((e) => e.deletedAt.isNull()))
        .get();
    final records = <AwardRecord>[];
    for (final r in rows) {
      final rec = _record(r);
      if (rec != null) records.add(rec);
    }
    return AwardLedger(records);
  }

  /// Appends [records] with a plain INSERT, skipping any whose id is already
  /// stored (an award is idempotent by its key). Returns the records written,
  /// in order. One transaction.
  Future<List<AwardRecord>> append(Iterable<AwardRecord> records) {
    return _db.transaction(() async {
      final written = <AwardRecord>[];
      for (final r in records) {
        final id = r.id.toString();
        final exists = await _db.customSelect(
          'SELECT 1 FROM xp_events WHERE id = ?',
          variables: [Variable<String>(id)],
        ).get();
        if (exists.isNotEmpty) continue;
        final stamp = _sync.stamp();
        await _db.into(_db.xpEvents).insert(
              XpEventsCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                kind: r.kind.wire,
                sourceKind: r.sourceKind,
                sourceId: r.sourceId,
                direction: r.direction.wire,
                ordinal: Value(r.ordinal),
                xp: Value(r.xp),
                stat: Value(r.stat?.dbValue),
                statXp: Value(r.statXp),
                occurredOn: r.occurredOn,
                occurredAtMs: r.occurredAtMs,
              ),
            );
        written.add(r);
      }
      return written;
    });
  }

  /// The most recent XP records in force, newest first (the XP history log).
  Future<List<AwardRecord>> recent(int limit) async =>
      (await ledger()).recent(limit);

  // ── badges and cards ────────────────────────────────────────────────────

  /// Writes the badge (a plain INSERT; a badge already stored is left). Returns
  /// whether it was new.
  Future<bool> recordBadge(
    String badgeKey, {
    required LocalDate on,
    required DateTime at,
  }) =>
      _recordOwned(
        table: 'badges',
        id: deterministicId(NaturallyKeyedTable.badges, [badgeKey]).toString(),
        key: badgeKey,
        on: on,
        at: at,
      );

  /// Writes the card (see [recordBadge]).
  Future<bool> recordCard(
    String cardKey, {
    required LocalDate on,
    required DateTime at,
  }) =>
      _recordOwned(
        table: 'rpg_cards',
        id: deterministicId(NaturallyKeyedTable.rpgCards, [cardKey]).toString(),
        key: cardKey,
        on: on,
        at: at,
      );

  Future<bool> _recordOwned({
    required String table,
    required String id,
    required String key,
    required LocalDate on,
    required DateTime at,
  }) {
    return _db.transaction(() async {
      final exists = await _db.customSelect(
        'SELECT 1 FROM $table WHERE id = ?',
        variables: [Variable<String>(id)],
      ).get();
      if (exists.isNotEmpty) return false;
      final stamp = _sync.stamp();
      if (table == 'badges') {
        await _db.into(_db.badges).insert(
              BadgesCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                badgeKey: key,
                earnedOn: on,
                earnedAtMs: at.millisecondsSinceEpoch,
              ),
            );
      } else {
        await _db.into(_db.rpgCards).insert(
              RpgCardsCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                cardKey: key,
                earnedOn: on,
                earnedAtMs: at.millisecondsSinceEpoch,
              ),
            );
      }
      return true;
    });
  }

  Future<Set<String>> ownedBadges() async => {
        for (final r in await (_db.select(_db.badges)
              ..where((b) => b.deletedAt.isNull()))
            .get())
          r.badgeKey,
      };

  Future<Set<String>> ownedCards() async => {
        for (final r in await (_db.select(_db.rpgCards)
              ..where((c) => c.deletedAt.isNull()))
            .get())
          r.cardKey,
      };

  /// The badges with the day each was earned.
  Future<Map<String, LocalDate>> badgeDates() async => {
        for (final r in await (_db.select(_db.badges)
              ..where((b) => b.deletedAt.isNull()))
            .get())
          r.badgeKey: r.earnedOn,
      };

  /// When each owned card was earned.
  Future<Map<String, LocalDate>> cardDates() async => {
        for (final r in await (_db.select(_db.rpgCards)
              ..where((c) => c.deletedAt.isNull()))
            .get())
          r.cardKey: r.earnedOn,
      };

  // ── profile ─────────────────────────────────────────────────────────────

  /// The stored identity, or null.
  Future<RpgProfileRow?> profile() =>
      (_db.select(_db.rpgProfiles)..where((p) => p.deletedAt.isNull()))
          .getSingleOrNull();

  /// Saves the name and avatar (the one row, written with its fixed id).
  /// Writes only what differs; two devices naming the character first write
  /// the same row and the merge is per field.
  Future<RpgProfileRow> saveProfile({
    Value<String> displayName = const Value.absent(),
    Value<String?> avatar = const Value.absent(),
  }) {
    return _db.transaction(() async {
      final existing = await _db.select(_db.rpgProfiles).getSingleOrNull();
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.rpgProfiles).insert(
              RpgProfilesCompanion.insert(
                id: rpgProfileId(),
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                displayName:
                    displayName.present ? displayName : const Value(''),
                avatar: avatar.present ? avatar : const Value(null),
              ),
            );
      } else {
        final nameChanged =
            displayName.present && displayName.value != existing.displayName;
        final avatarChanged = avatar.present && avatar.value != existing.avatar;
        if (!nameChanged && !avatarChanged && existing.deletedAt == null) {
          return existing;
        }
        await (_db.update(_db.rpgProfiles)
              ..where((p) => p.id.equals(existing.id)))
            .write(
          RpgProfilesCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            displayName: nameChanged ? displayName : const Value.absent(),
            avatar: avatarChanged ? avatar : const Value.absent(),
            deletedAt: const Value(null),
          ),
        );
      }
      return (await profile())!;
    });
  }

  // ── the character ───────────────────────────────────────────────────────

  /// The character as of [today]: every figure folded from the stored facts.
  Future<CharacterState> characterState({required LocalDate today}) async {
    final ledger = await this.ledger();
    return CharacterState(
      ledger: ledger,
      hardMode: hardModeOf(ledger, today),
      badges: await ownedBadges(),
      cards: await ownedCards(),
      profile: await profile(),
      today: today,
    );
  }

  /// The hard-mode state at [today]: the switch events and the days with a
  /// completion, folded.
  static HardModeState hardModeOf(AwardLedger ledger, LocalDate today) =>
      deriveHardMode(
        toggles: HardModeToggle.fromLedger(ledger),
        activeDates: activeDatesOf(ledger),
        today: today,
      );

  /// Every local day with at least one completion in force (a task, a habit or
  /// a focus session): what hard mode judges a day by.
  static Set<LocalDate> activeDatesOf(AwardLedger ledger) => {
        for (final r in ledger.effective)
          if (r.kind == AwardKind.taskComplete ||
              r.kind == AwardKind.habitComplete ||
              r.kind == AwardKind.focusSession)
            r.occurredOn,
      };
}
