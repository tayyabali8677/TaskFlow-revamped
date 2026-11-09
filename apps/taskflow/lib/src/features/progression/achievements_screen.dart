/// Achievements (S-74): every badge of the catalogue, earned or not.
///
/// Unearned badges still render, with their progress where it is measured and
/// the exact condition in the detail. A tier is a word and a shape, never only
/// a colour. Badge names and descriptions come from the catalogue in
/// tf_domain (English until the translation pass).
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
import 'progression_providers.dart';

String tierName(AppLocalizations l10n, BadgeTier t) => switch (t) {
      BadgeTier.bronze => l10n.rbadgeTierBronze,
      BadgeTier.silver => l10n.rbadgeTierSilver,
      BadgeTier.gold => l10n.rbadgeTierGold,
      BadgeTier.diamond => l10n.rbadgeTierDiamond,
    };

/// A shape per tier, so the tier reads without colour.
IconData tierShape(BadgeTier t) => switch (t) {
      BadgeTier.bronze => Icons.circle_outlined,
      BadgeTier.silver => Icons.square_outlined,
      BadgeTier.gold => Icons.hexagon_outlined,
      BadgeTier.diamond => Icons.diamond_outlined,
    };

enum _StateFilter { all, earned, notYet }

class AchievementsSection extends ConsumerStatefulWidget {
  const AchievementsSection({super.key});

  @override
  ConsumerState<AchievementsSection> createState() =>
      _AchievementsSectionState();
}

class _AchievementsSectionState extends ConsumerState<AchievementsSection> {
  BadgeTier? _tier;
  _StateFilter _state = _StateFilter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final board = ref.watch(badgeBoardProvider);
    return board.when(
      skipLoadingOnReload: true,
      loading: () => sectionLoading(context, rows: 6),
      error: (_, __) => sectionError(
        context,
        onRetry: () => ref.invalidate(badgeBoardProvider),
      ),
      data: (b) {
        final summary = BadgeEvaluator.summary(b.owned.keys.toSet());
        final shown = [
          for (final def in badgeCatalogue)
            if ((_tier == null || def.tier == _tier) &&
                switch (_state) {
                  _StateFilter.all => true,
                  _StateFilter.earned => b.owned.containsKey(def.key),
                  _StateFilter.notYet => !b.owned.containsKey(def.key),
                })
              def,
        ];
        return Column(
          key: const ValueKey('rbadge-section'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.rpgTabAchievements),
            Text(
              l10n.rbadgeSummary(
                  summary.earned, summary.total, summary.percent),
              key: const ValueKey('rbadge-summary'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: TfSpacing.s2),
            TfProgressBar(
              value: summary.total == 0 ? 0 : summary.earned / summary.total,
              semanticLabel: l10n.rbadgeSummary(
                summary.earned,
                summary.total,
                summary.percent,
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            Wrap(
              spacing: TfSpacing.s5,
              runSpacing: TfSpacing.s2,
              children: [
                for (final t in BadgeTier.values)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(tierShape(t), size: 16),
                      const SizedBox(width: TfSpacing.s2),
                      Flexible(
                        child: Text(l10n.rbadgeTierCount(
                          tierName(l10n, t),
                          summary.earnedByTier[t] ?? 0,
                          summary.totalByTier[t] ?? 0,
                        )),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: TfSpacing.s5),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: [
                TfChip.selectable(
                  key: const ValueKey('rbadge-tier-all'),
                  label: l10n.rbadgeFilterAll,
                  selected: _tier == null,
                  onSelectedChanged: (_) => setState(() => _tier = null),
                ),
                for (final t in BadgeTier.values)
                  TfChip.selectable(
                    key: ValueKey('rbadge-tier-${t.wire}'),
                    label: tierName(l10n, t),
                    selected: _tier == t,
                    onSelectedChanged: (_) =>
                        setState(() => _tier = _tier == t ? null : t),
                  ),
                TfChip.selectable(
                  key: const ValueKey('rbadge-state-earned'),
                  label: l10n.rbadgeStateEarned,
                  selected: _state == _StateFilter.earned,
                  onSelectedChanged: (_) => setState(() => _state =
                      _state == _StateFilter.earned
                          ? _StateFilter.all
                          : _StateFilter.earned),
                ),
                TfChip.selectable(
                  key: const ValueKey('rbadge-state-notyet'),
                  label: l10n.rbadgeStateNotYet,
                  selected: _state == _StateFilter.notYet,
                  onSelectedChanged: (_) => setState(() => _state =
                      _state == _StateFilter.notYet
                          ? _StateFilter.all
                          : _StateFilter.notYet),
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s5),
            if (shown.isEmpty)
              TfEmptyState.noResults(
                title: l10n.rbadgeNoMatchTitle,
                message: l10n.rbadgeNoMatchBody,
                clearLabel: l10n.rbadgeClear,
                onClear: () => setState(() {
                  _tier = null;
                  _state = _StateFilter.all;
                }),
              )
            else
              LayoutBuilder(
                builder: (context, box) {
                  const gap = TfSpacing.s4;
                  final cols = (box.maxWidth / 200).floor().clamp(1, 5);
                  final width = (box.maxWidth - gap * (cols - 1)) / cols;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final def in shown)
                        SizedBox(
                          width: width,
                          child: _BadgeTile(
                            def: def,
                            earned: b.owned[def.key],
                            progress: BadgeEvaluator.progress(
                              def,
                              b.facts,
                              owned: b.owned.containsKey(def.key),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({
    required this.def,
    required this.earned,
    required this.progress,
  });

  final BadgeDef def;
  final LocalDate? earned;
  final BadgeProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final owned = earned != null;
    final tier = tierName(l10n, def.tier);
    final state = owned ? l10n.rbadgeStateEarned : l10n.rbadgeStateNotYet;
    return Semantics(
      button: true,
      label: l10n.rbadgeTileLabel(def.name, tier, state),
      excludeSemantics: true,
      onTap: () => showBadgeDetail(context, def, earned, progress),
      child: InkWell(
        key: ValueKey('rbadge-${def.key}'),
        borderRadius: BorderRadius.circular(TfRadius.md),
        onTap: () => showBadgeDetail(context, def, earned, progress),
        child: Container(
          padding: const EdgeInsets.all(TfSpacing.s4),
          decoration: BoxDecoration(
            color: owned ? c.surface : c.surfaceSubtle,
            borderRadius: BorderRadius.circular(TfRadius.md),
            border: Border.all(color: c.borderDivider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Opacity(
                opacity: owned ? 1 : 0.4,
                child: Text(def.emoji, style: const TextStyle(fontSize: 28)),
              ),
              const SizedBox(height: TfSpacing.s2),
              Text(def.name, style: theme.textTheme.titleSmall),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(tierShape(def.tier), size: 14, color: c.textSecondary),
                  const SizedBox(width: TfSpacing.s2),
                  Flexible(
                    child: Text(
                      tier,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: c.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: TfSpacing.s2),
              if (owned)
                Text(
                  _earnedText(context, earned!),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: c.textSecondary),
                )
              else ...[
                ExcludeSemantics(
                  child: TfProgressBar(
                    value: progress.fraction,
                    semanticLabel: def.name,
                  ),
                ),
                const SizedBox(height: TfSpacing.s2),
                Text(
                  l10n.rbadgeProgress(progress.current, progress.target),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: c.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _earnedText(BuildContext context, LocalDate date) {
  final locale = Localizations.localeOf(context).toString();
  final l10n = context.l10n;
  return l10n.rbadgeEarnedOn(DateFormat.yMMMd(locale).format(dateTimeOf(date)));
}

/// The detail of a badge, with the exact condition.
Future<void> showBadgeDetail(
  BuildContext context,
  BadgeDef def,
  LocalDate? earned,
  BadgeProgress progress,
) {
  final l10n = context.l10n;
  return showTfSheet<void>(
    context,
    dismissLabel: l10n.rbadgeClose,
    title: def.name,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final c = TfColorSet.of(ctx);
      return Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(def.emoji, style: const TextStyle(fontSize: 40)),
                const SizedBox(width: TfSpacing.s4),
                Icon(tierShape(def.tier), size: 18),
                const SizedBox(width: TfSpacing.s2),
                Text(tierName(l10n, def.tier)),
              ],
            ),
            const SizedBox(height: TfSpacing.s4),
            Text(l10n.rbadgeCondition, style: theme.textTheme.titleSmall),
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.rbadgeNeeds(def.description, def.target),
              key: const ValueKey('rbadge-detail-condition'),
            ),
            const SizedBox(height: TfSpacing.s3),
            if (earned != null)
              Text(
                _earnedText(ctx, earned),
                key: const ValueKey('rbadge-detail-earned'),
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: c.textSecondary),
              )
            else
              Text(
                l10n.rbadgeProgress(progress.current, progress.target),
                key: const ValueKey('rbadge-detail-progress'),
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: c.textSecondary),
              ),
            const SizedBox(height: TfSpacing.s5),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TfButton.secondary(
                label: l10n.rbadgeClose,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
          ],
        ),
      );
    },
  );
}
