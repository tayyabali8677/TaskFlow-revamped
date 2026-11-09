/// Seasons (S-73): the 30-day personal season in progress, the best earlier
/// season as the rival, and the history with each season's rank.
///
/// Seasons are a calendar function of the award ledger (decision P7-D8):
/// nothing is stored, so two devices always show the same seasons. Season 1
/// begins on the day of the first award. A first season has no rival; it says
/// so in an encouraging way and shows no projected rank (decision P7-G8).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import 'character_screen.dart'
    show SectionHeading, sectionError, sectionLoading;
import 'history_providers.dart';

String rankName(AppLocalizations l10n, SeasonRank rank) => switch (rank) {
      SeasonRank.bronze => l10n.rseasonRankBronze,
      SeasonRank.silver => l10n.rseasonRankSilver,
      SeasonRank.gold => l10n.rseasonRankGold,
      SeasonRank.platinum => l10n.rseasonRankPlatinum,
      SeasonRank.diamond => l10n.rseasonRankDiamond,
      SeasonRank.legend => l10n.rseasonRankLegend,
    };

String _range(BuildContext context, SeasonWindow w) {
  final locale = Localizations.localeOf(context).toString();
  final f = DateFormat.MMMd(locale);
  return context.l10n.rseasonRange(
    f.format(dateTimeOf(w.start)),
    f.format(dateTimeOf(w.end)),
  );
}

class SeasonsSection extends ConsumerWidget {
  const SeasonsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final board = ref.watch(seasonBoardProvider);
    return board.when(
      skipLoadingOnReload: true,
      loading: () => sectionLoading(context, rows: 5),
      error: (_, __) => sectionError(
        context,
        onRetry: () => ref.invalidate(seasonBoardProvider),
      ),
      data: (b) {
        final active = b.active;
        return Column(
          key: const ValueKey('rseason-section'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (active == null)
              TfEmptyState.allDone(
                title: l10n.rseasonNoneTitle,
                message: l10n.rseasonNoneBody,
              )
            else
              _ActiveHero(season: active),
            const SizedBox(height: TfSpacing.s4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TfButton.tertiary(
                key: const ValueKey('rseason-ranks'),
                label: l10n.rseasonRankHelpOpen,
                onPressed: () => _showRanks(context),
              ),
            ),
            if (b.history.isNotEmpty) ...[
              const SizedBox(height: TfSpacing.s5),
              SectionHeading(l10n.rseasonHistoryHeading),
              for (final s in b.history) _HistoryRow(season: s),
            ],
          ],
        );
      },
    );
  }
}

class _ActiveHero extends StatelessWidget {
  const _ActiveHero({required this.season});

  final SeasonSummary season;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final rival = season.rivalXp;
    return Container(
      key: const ValueKey('rseason-active'),
      padding: const EdgeInsets.all(TfSpacing.s5),
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.rpgSeasonHeading(season.window.number),
              style: theme.textTheme.headlineSmall,
            ),
          ),
          Text(
            '${_range(context, season.window)} · '
            '${l10n.rseasonDaysLeft(season.daysRemaining)}',
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: TfSpacing.s4),
          Wrap(
            spacing: TfSpacing.s6,
            runSpacing: TfSpacing.s2,
            children: [
              Text(
                l10n.rseasonXp(season.xpEarned),
                key: const ValueKey('rseason-xp'),
                style: theme.textTheme.titleMedium,
              ),
              Text(
                l10n.rseasonTasks(season.tasksCompleted),
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s4),
          if (!season.hasRival)
            Text(
              l10n.rseasonFirst,
              key: const ValueKey('rseason-first'),
              style: theme.textTheme.bodyMedium,
            )
          else ...[
            TfProgressBar(
              value: (season.xpEarned / rival).clamp(0.0, 1.0),
              semanticLabel: l10n.rseasonRival(rival),
            ),
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.rseasonRival(rival),
              key: const ValueKey('rseason-rival'),
            ),
            Text(
              season.gap > 0 ? l10n.rseasonGap(season.gap) : l10n.rseasonAhead,
              key: const ValueKey('rseason-gap'),
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.rseasonProjected(
                season.projectedXp,
                rankName(l10n, season.projectedRank),
              ),
              key: const ValueKey('rseason-projected'),
              style:
                  theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.season});

  final SeasonSummary season;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final rank = season.rank;
    final label = rank == null ? '' : rankName(l10n, rank);
    return Semantics(
      button: true,
      label: l10n.rseasonRowLabel(
        season.window.number,
        season.xpEarned,
        label,
      ),
      excludeSemantics: true,
      onTap: () => _showSeason(context, season),
      child: InkWell(
        key: ValueKey('rseason-row-${season.window.number}'),
        borderRadius: BorderRadius.circular(TfRadius.md),
        onTap: () => _showSeason(context, season),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s4,
              runSpacing: TfSpacing.s2,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.rpgSeasonHeading(season.window.number),
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      _range(context, season.window),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
                Text(l10n.rseasonXp(season.xpEarned)),
                if (rank != null) TfBadge.label(label: label),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _showSeason(BuildContext context, SeasonSummary s) {
  final l10n = context.l10n;
  return showTfSheet<void>(
    context,
    dismissLabel: l10n.rseasonClose,
    title: l10n.rpgSeasonHeading(s.window.number),
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_range(ctx, s.window), style: theme.textTheme.titleSmall),
            const SizedBox(height: TfSpacing.s3),
            Text(l10n.rseasonXp(s.xpEarned)),
            Text(l10n.rseasonTasks(s.tasksCompleted)),
            Text(s.hasRival ? l10n.rseasonRival(s.rivalXp) : l10n.rseasonFirst),
            if (s.rank != null)
              Text(
                l10n.rseasonRankEarned(rankName(l10n, s.rank!)),
                key: const ValueKey('rseason-detail-rank'),
                style: theme.textTheme.titleSmall,
              ),
            const SizedBox(height: TfSpacing.s5),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TfButton.secondary(
                label: l10n.rseasonClose,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> _showRanks(BuildContext context) {
  final l10n = context.l10n;
  return showTfSheet<void>(
    context,
    dismissLabel: l10n.rseasonClose,
    title: l10n.rseasonRankHelpTitle,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.rseasonRankHelpBody),
            const SizedBox(height: TfSpacing.s3),
            for (final r in SeasonRank.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: TfSpacing.s1),
                child: Text(
                  r == SeasonRank.bronze
                      ? l10n.rseasonRankBelow(
                          rankName(l10n, r),
                          (SeasonRank.silver.minRatio * 100).round(),
                        )
                      : l10n.rseasonRankFrom(
                          rankName(l10n, r),
                          (r.minRatio * 100).round(),
                        ),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            const SizedBox(height: TfSpacing.s3),
            Text(l10n.rseasonRankFirstRule),
            const SizedBox(height: TfSpacing.s5),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TfButton.secondary(
                label: l10n.rseasonClose,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
          ],
        ),
      );
    },
  );
}
