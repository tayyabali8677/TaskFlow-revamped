/// The collectible card catalogue and unlocker (S-71).
///
/// Ported from the old `CARD_CATALOG`. The old per-card quotes are not carried
/// over (the design brief says not to copy them unless backed by program
/// rules); each card keeps a name, category, rarity, emoji, a short description
/// and the unlock hint the screen shows for a locked card.
library;

import 'xp_rules.dart';

enum CardRarity {
  common('common'),
  rare('rare'),
  epic('epic'),
  legendary('legendary');

  const CardRarity(this.wire);
  final String wire;
}

enum CardCategory {
  confidence('Confidence'),
  strength('Strength'),
  discipline('Discipline'),
  wisdom('Wisdom'),
  focus('Focus');

  const CardCategory(this.label);
  final String label;
}

/// What a card's unlock rule reads.
final class CardContext {
  const CardContext({
    this.level = 1,
    this.tasksCompleted = 0,
    this.badges = 0,
    this.longestStreak = 0,
    this.seasonsCompleted = 0,
    this.programDays = 0,
    this.stats = const {},
  });

  final int level;
  final int tasksCompleted;
  final int badges;
  final int longestStreak;
  final int seasonsCompleted;

  /// Checked-in days of the 66-day program.
  final int programDays;

  /// Stat XP per stat; a missing stat reads as zero.
  final Map<RpgStat, int> stats;

  int statXp(RpgStat s) => stats[s] ?? 0;
}

/// One card.
final class CardDef {
  const CardDef({
    required this.key,
    required this.name,
    required this.category,
    required this.rarity,
    required this.emoji,
    required this.description,
    required this.hint,
    required this.unlock,
  });

  /// Stable id, also the natural key of the owned-card row.
  final String key;
  final String name;
  final CardCategory category;
  final CardRarity rarity;
  final String emoji;
  final String description;

  /// What a locked card tells the user to do. Never blank.
  final String hint;
  final bool Function(CardContext ctx) unlock;
}

/// The catalogue, in display order.
final List<CardDef> cardCatalogue = List.unmodifiable([
  CardDef(
    key: 'first_light',
    name: 'First Light',
    category: CardCategory.confidence,
    rarity: CardRarity.common,
    emoji: '🌅',
    description: 'Every reset begins with a single step.',
    hint: 'Reach Level 2',
    unlock: (c) => c.level >= 2,
  ),
  CardDef(
    key: 'iron_will',
    name: 'Iron Will',
    category: CardCategory.discipline,
    rarity: CardRarity.common,
    emoji: '🛡️',
    description: 'You keep going when it is dull.',
    hint: 'Complete 25 tasks',
    unlock: (c) => c.tasksCompleted >= 25,
  ),
  CardDef(
    key: 'bookworm',
    name: 'The Scholar',
    category: CardCategory.wisdom,
    rarity: CardRarity.common,
    emoji: '📚',
    description: 'Knowledge compounds quietly.',
    hint: 'Intelligence stat to Level 5',
    unlock: (c) => statLevel(c.statXp(RpgStat.intelligence)) >= 5,
  ),
  CardDef(
    key: 'deep_diver',
    name: 'Deep Diver',
    category: CardCategory.focus,
    rarity: CardRarity.rare,
    emoji: '🌊',
    description: 'In stillness, the mind sharpens.',
    hint: 'Focus stat to Level 5',
    unlock: (c) => statLevel(c.statXp(RpgStat.focus)) >= 5,
  ),
  CardDef(
    key: 'titan',
    name: 'Titan',
    category: CardCategory.strength,
    rarity: CardRarity.rare,
    emoji: '🏔️',
    description: 'The body you build carries the life you want.',
    hint: 'Strength stat to Level 6',
    unlock: (c) => statLevel(c.statXp(RpgStat.strength)) >= 6,
  ),
  CardDef(
    key: 'streak_keeper',
    name: 'Streak Keeper',
    category: CardCategory.discipline,
    rarity: CardRarity.rare,
    emoji: '🔥',
    description: 'Chains are forged one day at a time.',
    hint: 'Hit a 7-day streak',
    unlock: (c) => c.longestStreak >= 7,
  ),
  CardDef(
    key: 'awakened',
    name: 'Awakened',
    category: CardCategory.confidence,
    rarity: CardRarity.epic,
    emoji: '⚡',
    description: 'You are no longer who you were.',
    hint: 'Reach Level 10',
    unlock: (c) => c.level >= 10,
  ),
  CardDef(
    key: 'monarch',
    name: 'Shadow Monarch',
    category: CardCategory.strength,
    rarity: CardRarity.epic,
    emoji: '👑',
    description: 'Arise.',
    hint: 'Reach Level 20',
    unlock: (c) => c.level >= 20,
  ),
  CardDef(
    key: 'sage_mind',
    name: 'Sage Mind',
    category: CardCategory.wisdom,
    rarity: CardRarity.epic,
    emoji: '🧙',
    description: 'The wise plan in decades, act in days.',
    hint: 'Earn 15 badges',
    unlock: (c) => c.badges >= 15,
  ),
  CardDef(
    key: 'unbroken',
    name: 'Unbroken',
    category: CardCategory.discipline,
    rarity: CardRarity.epic,
    emoji: '💎',
    description: 'Thirty days. No retreat.',
    hint: 'Hit a 30-day streak',
    unlock: (c) => c.longestStreak >= 30,
  ),
  CardDef(
    key: 'season_victor',
    name: 'Season Victor',
    category: CardCategory.confidence,
    rarity: CardRarity.rare,
    emoji: '🏆',
    description: 'You beat your past self. Again.',
    hint: 'Complete a season',
    unlock: (c) => c.seasonsCompleted >= 1,
  ),
  CardDef(
    key: 'reset_complete',
    name: 'Reborn',
    category: CardCategory.confidence,
    rarity: CardRarity.legendary,
    emoji: '🔱',
    description: '66 days. A new identity, fully installed.',
    hint: 'Finish the 66-day program',
    unlock: (c) => c.programDays >= 66,
  ),
  CardDef(
    key: 'ascendant',
    name: 'Ascendant',
    category: CardCategory.strength,
    rarity: CardRarity.legendary,
    emoji: '🌟',
    description: 'Few ever climb this high.',
    hint: 'Reach Level 50',
    unlock: (c) => c.level >= 50,
  ),
  CardDef(
    key: 'polymath',
    name: 'Polymath',
    category: CardCategory.wisdom,
    rarity: CardRarity.legendary,
    emoji: '♾️',
    description: 'Master of every discipline.',
    hint: 'All five stats to Level 8',
    unlock: (c) => RpgStat.values.every((s) => statLevel(c.statXp(s)) >= 8),
  ),
]);

/// Evaluates the card catalogue.
abstract final class CardUnlocker {
  static CardDef? byKey(String key) {
    for (final c in cardCatalogue) {
      if (c.key == key) return c;
    }
    return null;
  }

  /// Cards whose rule holds and that are not in [owned], in catalogue order.
  static List<CardDef> newlyUnlocked(CardContext ctx, Set<String> owned) => [
        for (final c in cardCatalogue)
          if (!owned.contains(c.key) && c.unlock(ctx)) c,
      ];

  /// Owned and total counts per rarity.
  static Map<CardRarity, ({int owned, int total})> progressByRarity(
    Set<String> owned,
  ) {
    final out = <CardRarity, ({int owned, int total})>{};
    for (final r in CardRarity.values) {
      final all = cardCatalogue.where((c) => c.rarity == r);
      out[r] = (
        owned: all.where((c) => owned.contains(c.key)).length,
        total: all.length,
      );
    }
    return out;
  }
}
