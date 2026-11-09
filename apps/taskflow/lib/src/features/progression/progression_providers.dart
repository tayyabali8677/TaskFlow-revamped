/// Live data of the progression screens (S-70 to S-76).
///
/// Every figure is derived from the award ledger and the stored rows on each
/// read (nothing is a stored total). Each provider reloads when anything the
/// game reads changes, so a section fails and loads on its own.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/providers.dart';
import '../../di/rpg_providers.dart';

/// Yields `load()` now and again on every change the game reads.
Stream<T> liveRpg<T>(Ref ref, Future<T> Function() load) async* {
  yield await load();
  await for (final _ in ref.watch(rpgChangesProvider)) {
    yield await load();
  }
}

/// The level, the five attributes and hard mode.
final characterProvider = StreamProvider.autoDispose<CharacterState>((ref) {
  final awards = ref.watch(rpgAwardRepositoryProvider);
  final today = ref.watch(todayProvider);
  return liveRpg(ref, () => awards.characterState(today: today));
});

/// How many XP lines the history sheet shows.
const int xpHistoryLimit = 100;

/// The newest in-force awards, newest first (XP and penalties; markers such
/// as lives and shields are not XP and are left out).
final recentAwardsProvider =
    StreamProvider.autoDispose<List<AwardRecord>>((ref) {
  final awards = ref.watch(rpgAwardRepositoryProvider);
  return liveRpg(ref, () => awards.recent(xpHistoryLimit));
});

/// The line under the character: cards, badges, shields, combo, the season.
final class CharacterSummary {
  const CharacterSummary({
    required this.cardsOwned,
    required this.badgesOwned,
    required this.shields,
    required this.combo,
    required this.season,
  });

  final int cardsOwned;
  final int badgesOwned;
  final int shields;
  final int combo;

  /// The season in progress, or null before the first XP.
  final SeasonSummary? season;
}

final characterSummaryProvider =
    StreamProvider.autoDispose<CharacterSummary>((ref) {
  final awards = ref.watch(rpgAwardRepositoryProvider);
  final today = ref.watch(todayProvider);
  return liveRpg(ref, () async {
    final state = await awards.characterState(today: today);
    final anchor = SeasonCalendar.anchorFor(state.ledger);
    return CharacterSummary(
      cardsOwned: state.cards.length,
      badgesOwned: state.badges.length,
      shields: state.shields,
      combo: state.combo,
      season: anchor == null
          ? null
          : SeasonEngine.active(
              state.ledger,
              SeasonCalendar(anchor),
              today: today,
            ),
    );
  });
});

const String celebrationsPreferenceKey = 'celebrations.enabled';

/// Whether celebrations are shown on this device (a device preference; on
/// unless switched off, and on when the setting cannot be read).
class CelebrationsEnabledNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    try {
      final prefs = ref.watch(localPreferencesProvider);
      return await prefs.get(celebrationsPreferenceKey) != 'false';
    } on Object {
      return true;
    }
  }

  /// Stores [value] and publishes it. Throws when the store fails; then
  /// nothing changed.
  Future<void> set(bool value) async {
    await ref
        .read(localPreferencesProvider)
        .set(celebrationsPreferenceKey, '$value');
    state = AsyncData(value);
  }
}

final celebrationsEnabledProvider =
    AsyncNotifierProvider<CelebrationsEnabledNotifier, bool>(
  CelebrationsEnabledNotifier.new,
);

/// Switches hard mode. Returns false when nothing was written (the award
/// pipeline swallows its own failures, so an empty outcome is a failure).
Future<bool> setHardMode(WidgetRef ref, {required bool enabled}) async {
  final outcome = await ref
      .read(rpgAwarderProvider)
      .setHardMode(enabled: enabled)
      .onError((_, __) => AwardOutcome.none);
  return !outcome.isEmpty;
}

// ── cards ─────────────────────────────────────────────────────────────────

/// The owned cards and the day each was earned.
final cardBoardProvider =
    StreamProvider.autoDispose<Map<String, LocalDate>>((ref) {
  final awards = ref.watch(rpgAwardRepositoryProvider);
  return liveRpg(ref, awards.cardDates);
});

// ── badges ────────────────────────────────────────────────────────────────

/// The owned badges with their dates, and the measured facts the progress
/// toward the rest is read from.
final class BadgeBoard {
  const BadgeBoard({required this.owned, required this.facts});

  final Map<String, LocalDate> owned;
  final BadgeFacts facts;
}

final badgeBoardProvider = StreamProvider.autoDispose<BadgeBoard>((ref) {
  final awards = ref.watch(rpgAwardRepositoryProvider);
  final awarder = ref.watch(rpgAwarderProvider);
  return liveRpg(ref, () async {
    final ledger = await awards.ledger();
    final owned = await awards.badgeDates();
    final facts = (await awarder.readBadgeFacts(ledger)).withDerived(
      totalXp: ledger.totalXp,
      level: ledger.level,
      badgesEarned: owned.length,
    );
    return BadgeBoard(owned: owned, facts: facts);
  });
});

// ── the 66-day program ────────────────────────────────────────────────────

/// A program that was reset or ended, for the history.
final class ProgramHistoryItem {
  const ProgramHistoryItem({
    required this.program,
    required this.checkedDays,
    required this.reset,
  });

  final RpgProgramRow program;
  final int checkedDays;

  /// Whether it was reset (archived) rather than still the current one.
  final bool reset;
}

final class ProgramBoard {
  const ProgramBoard({required this.current, required this.history});

  /// The program in progress, or null when none was started (or it was
  /// reset and no new one begun).
  final ProgramView? current;

  /// Earlier programs, newest first.
  final List<ProgramHistoryItem> history;
}

final programBoardProvider = StreamProvider.autoDispose<ProgramBoard>((ref) {
  final programs = ref.watch(rpgProgramRepositoryProvider);
  return liveRpg(ref, () async {
    final now = await programs.currentProgram();
    final current = now == null ? null : await programs.viewOf(now.id);
    final history = <ProgramHistoryItem>[];
    for (final p in await programs.history()) {
      if (p.id == now?.id) continue;
      history.add(ProgramHistoryItem(
        program: p,
        checkedDays: (await programs.daysOf(p.id)).length,
        reset: p.archivedAt != null,
      ));
    }
    return ProgramBoard(current: current, history: history);
  });
});
