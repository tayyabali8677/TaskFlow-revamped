/// A challenge as the screens show it (S-38).
///
/// The stored `status` holds only the person's own decision ("abandoned").
/// Whether a challenge is running, completed or failed is derived from the
/// habit's history by `ChallengeProgress` and never written back, so it cannot
/// disagree with the completions it is made of.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

enum ChallengeState { active, completed, failed, abandoned }

final class ChallengeView {
  const ChallengeView._(this.row, this.progress, this.state);

  factory ChallengeView.of(
    HabitChallengeRow row,
    HabitHistory history,
    LocalDate today,
  ) {
    final progress = ChallengeProgress.of(
      history,
      HabitChallenge(
        startDate: row.startDate,
        endDate: row.endDate,
        targetDays: row.targetDays,
      ),
      today,
    );
    final state = row.status == 'abandoned'
        ? ChallengeState.abandoned
        : switch (progress.status) {
            ChallengeStatus.active => ChallengeState.active,
            ChallengeStatus.completed => ChallengeState.completed,
            ChallengeStatus.failed => ChallengeState.failed,
          };
    return ChallengeView._(row, progress, state);
  }

  final HabitChallengeRow row;
  final ChallengeProgress progress;
  final ChallengeState state;

  /// 0..1, for the ring.
  double get fraction => row.targetDays == 0
      ? 0
      : (progress.completed / row.targetDays).clamp(0, 1).toDouble();

  /// The day cells of the window, oldest first.
  List<HabitDayCell> days(HabitHistory history, LocalDate today) {
    final cells = <HabitDayCell>[];
    var d = row.startDate;
    while (d <= row.endDate) {
      cells.add(HabitDayCell(d, history.stateOn(d, today)));
      d = d.addDays(1);
    }
    return cells;
  }
}

/// The running challenge and the past ones of [challenges], newest start
/// first.
final class ChallengeSplit {
  const ChallengeSplit(this.active, this.history);

  factory ChallengeSplit.of(
    List<HabitChallengeRow> challenges,
    HabitHistory history,
    LocalDate today,
  ) {
    final views = [
      for (final c in challenges) ChallengeView.of(c, history, today),
    ]..sort((a, b) => b.row.startDate.compareTo(a.row.startDate));
    final running = views.where((v) => v.state == ChallengeState.active);
    final active = running.isEmpty ? null : running.first;
    return ChallengeSplit(active, [
      for (final v in views)
        if (v != active) v,
    ]);
  }

  final ChallengeView? active;
  final List<ChallengeView> history;
}
