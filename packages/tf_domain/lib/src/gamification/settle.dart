/// Badge and card settling: the fixpoint after any new award.
///
/// A badge gives 10 XP and a card gives 15, and XP can raise the level that
/// unlocks the next badge or card, so one award can cascade. [settle] repeats
/// until nothing new unlocks. The unlock sets only ever grow, so the result is
/// the least fixpoint and does not depend on the order the inputs arrived in.
library;

import '../value_objects/local_date.dart';
import 'award_engine.dart';
import 'award_ledger.dart';
import 'award_record.dart';
import 'badge_catalogue.dart';
import 'card_catalogue.dart';

/// The outcome of [settle].
final class SettleResult {
  const SettleResult({
    required this.ledger,
    required this.records,
    required this.newBadges,
    required this.newCards,
  });

  /// The ledger including the new records.
  final AwardLedger ledger;

  /// The new XP records for the badges and cards unlocked.
  final List<AwardRecord> records;

  /// Keys of the badges newly earned, in the order they unlocked.
  final List<String> newBadges;

  /// Keys of the cards newly unlocked, in the order they unlocked.
  final List<String> newCards;

  bool get isEmpty => newBadges.isEmpty && newCards.isEmpty;
}

/// Evaluates every badge and card against [facts] and the [ledger], awarding
/// each newly met one, until nothing changes.
///
/// [facts] supplies the counts the ledger cannot know (tasks, notes, focus
/// time); its `totalXp`, `level` and `badgesEarned` are replaced from the
/// ledger and the owned set on every round.
///
/// [longestStreak], [seasonsCompleted] and [programDays] feed the card rules.
SettleResult settle({
  required AwardLedger ledger,
  required BadgeFacts facts,
  required Set<String> ownedBadges,
  required Set<String> ownedCards,
  required LocalDate on,
  required DateTime at,
  int seasonsCompleted = 0,
  int programDays = 0,
}) {
  var current = ledger;
  final badges = {...ownedBadges};
  final cards = {...ownedCards};
  final newBadges = <String>[];
  final newCards = <String>[];
  final records = <AwardRecord>[];

  // Each round must add at least one badge or card, so this terminates after
  // at most catalogue-size rounds. The bound is a belt and braces guard.
  final maxRounds = badgeCatalogue.length + cardCatalogue.length + 1;
  for (var round = 0; round < maxRounds; round++) {
    final f = facts.withDerived(
      totalXp: current.totalXp,
      level: current.level,
      badgesEarned: badges.length,
    );
    final earnedBadges = BadgeEvaluator.newlyEarned(f, badges);
    final ctx = CardContext(
      level: current.level,
      tasksCompleted: facts.tasksCompleted,
      badges: badges.length + earnedBadges.length,
      longestStreak: facts.longestStreak,
      seasonsCompleted: seasonsCompleted,
      programDays: programDays,
      stats: current.statTotals,
    );
    final unlockedCards = CardUnlocker.newlyUnlocked(ctx, cards);
    if (earnedBadges.isEmpty && unlockedCards.isEmpty) break;

    final round0 = <AwardRecord>[];
    for (final b in earnedBadges) {
      badges.add(b.key);
      newBadges.add(b.key);
      round0.addAll(
        AwardEngine.badgeEarned(current, badgeKey: b.key, on: on, at: at),
      );
    }
    for (final c in unlockedCards) {
      cards.add(c.key);
      newCards.add(c.key);
      round0.addAll(
        AwardEngine.cardEarned(current, cardKey: c.key, on: on, at: at),
      );
    }
    records.addAll(round0);
    current = current.plus(round0);
  }
  return SettleResult(
    ledger: current,
    records: List.unmodifiable(records),
    newBadges: List.unmodifiable(newBadges),
    newCards: List.unmodifiable(newCards),
  );
}
