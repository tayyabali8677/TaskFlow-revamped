/// Live data of the seasons and records screens (S-73, S-76).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/providers.dart';
import '../../di/rpg_providers.dart';
import 'progression_providers.dart' show liveRpg;

/// The season in progress and the closed ones, newest first.
final class SeasonBoard {
  const SeasonBoard({required this.active, required this.history});

  /// Null before the first award.
  final SeasonSummary? active;

  /// Closed seasons, newest first (never the active one).
  final List<SeasonSummary> history;
}

final seasonBoardProvider = StreamProvider.autoDispose<SeasonBoard>((ref) {
  final awards = ref.watch(rpgAwardRepositoryProvider);
  final today = ref.watch(todayProvider);
  return liveRpg(ref, () async {
    final ledger = await awards.ledger();
    final anchor = SeasonCalendar.anchorFor(ledger);
    if (anchor == null || today.isBefore(anchor)) {
      return const SeasonBoard(active: null, history: []);
    }
    final calendar = SeasonCalendar(anchor);
    final all = SeasonEngine.history(ledger, calendar, today: today);
    return SeasonBoard(
      active: all.isEmpty ? null : all.last,
      history: [
        for (final s in all.reversed)
          if (!s.isActive) s,
      ],
    );
  });
});

/// What the records and the wrapped are folded from.
final class HistoryBoard {
  const HistoryBoard({required this.history, required this.ledger});

  final ProgressHistory history;
  final AwardLedger ledger;
}

final historyBoardProvider = StreamProvider.autoDispose<HistoryBoard>((ref) {
  final awards = ref.watch(rpgAwardRepositoryProvider);
  final reader = ref.watch(progressHistoryReaderProvider);
  return liveRpg(
    ref,
    () async => HistoryBoard(
      history: await reader.read(),
      ledger: await awards.ledger(),
    ),
  );
});
