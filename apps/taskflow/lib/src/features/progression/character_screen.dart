/// The character (S-70): level and XP, the five attributes, hard mode, recent
/// XP, and the counts that lead to the other sections.
///
/// Every section reads its own provider and handles its own loading and error,
/// so one failing read does not take the screen down. Nothing here is stored:
/// level, attributes, lives and streaks are folds of the award ledger.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import 'progression_labels.dart';
import 'progression_providers.dart';

/// All sections of the character, in one column on a phone and two on a wide
/// window.
class CharacterSections extends StatelessWidget {
  const CharacterSections({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        const gap = SizedBox(height: TfSpacing.s6);
        const left = <Widget>[IdentitySection(), gap, StatsSection()];
        const right = <Widget>[
          HardModeSection(),
          gap,
          SummarySection(),
          gap,
          RecentSection(),
          gap,
          CelebrationsSection(),
        ];
        if (box.maxWidth < 800) {
          return const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [...left, gap, ...right],
          );
        }
        return const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Column(children: left)),
            SizedBox(width: TfSpacing.s6),
            Expanded(child: Column(children: right)),
          ],
        );
      },
    );
  }
}

/// A heading above a block of the screen.
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: TfSpacing.s3),
        child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        ),
      );
}

/// The skeleton and the error of one section.
Widget sectionLoading(BuildContext context, {int rows = 3}) => TfSkeletonList(
      semanticLabel: context.l10n.rpgLoading,
      rows: rows,
    );

Widget sectionError(
  BuildContext context, {
  required VoidCallback onRetry,
}) {
  final l10n = context.l10n;
  return TfErrorState.component(
    title: l10n.rpgLoadErrorTitle,
    message: l10n.rpgLoadError,
    retryLabel: l10n.rpgRetry,
    onRetry: onRetry,
  );
}

// ── identity ──────────────────────────────────────────────────────────────

class IdentitySection extends ConsumerWidget {
  const IdentitySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(characterProvider);
    return state.when(
      skipLoadingOnReload: true,
      loading: () => sectionLoading(context, rows: 2),
      error: (_, __) => sectionError(context,
          onRetry: () => ref.invalidate(characterProvider)),
      data: (character) => _Identity(character: character),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({required this.character});

  final CharacterState character;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final p = character.progress;
    final fraction = p.needed <= 0 ? 0.0 : p.current / p.needed;
    final name = character.profile?.displayName ?? '';
    return Column(
      key: const ValueKey('rpg-identity'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (name.trim().isNotEmpty)
          Text(name, style: theme.textTheme.titleMedium),
        Semantics(
          header: true,
          child: Text(
            l10n.rpgLevel(character.level),
            key: const ValueKey('rpg-level'),
            style: theme.textTheme.displaySmall,
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        TfProgressBar(
          value: fraction,
          semanticLabel: l10n.rpgLevelBarLabel(character.level),
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(
          l10n.rpgXpInLevel(p.current, p.needed),
          style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
        ),
        Text(
          l10n.rpgTotalXp(character.totalXp),
          key: const ValueKey('rpg-total-xp'),
          style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
        ),
        if (character.totalXp == 0) ...[
          const SizedBox(height: TfSpacing.s5),
          Container(
            key: const ValueKey('rpg-beginning'),
            padding: const EdgeInsets.all(TfSpacing.s5),
            decoration: BoxDecoration(
              color: c.surfaceSubtle,
              borderRadius: BorderRadius.circular(TfRadius.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.rpgBeginningTitle,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: TfSpacing.s2),
                Text(l10n.rpgBeginningBody, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ── attributes ────────────────────────────────────────────────────────────

class StatsSection extends ConsumerWidget {
  const StatsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(characterProvider);
    return Column(
      key: const ValueKey('rpg-stats'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.rpgStatsHeading),
        state.when(
          skipLoadingOnReload: true,
          loading: () => sectionLoading(context, rows: 5),
          error: (_, __) => sectionError(
            context,
            onRetry: () => ref.invalidate(characterProvider),
          ),
          data: (character) => Column(
            children: [
              for (final stat in RpgStat.values)
                _StatTile(character: character, stat: stat),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.character, required this.stat});

  final CharacterState character;
  final RpgStat stat;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final level = character.statLevelOf(stat);
    final xp = character.statXp(stat);
    final name = statName(l10n, stat);
    final p = statProgress(character.statXp(stat));
    final fraction = p.needed <= 0 ? 0.0 : p.current / p.needed;
    return Semantics(
      button: true,
      label: '$name, ${l10n.rpgStatLevelXp(level, xp)}',
      excludeSemantics: true,
      onTap: () => showStatDetail(context, character, stat),
      child: InkWell(
        key: ValueKey('rpg-stat-${stat.dbValue}'),
        borderRadius: BorderRadius.circular(TfRadius.md),
        onTap: () => showStatDetail(context, character, stat),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: TfSpacing.s4,
                  children: [
                    Text(name, style: theme.textTheme.titleSmall),
                    Text(
                      l10n.rpgStatLevelXp(level, xp),
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: TfSpacing.s2),
                ExcludeSemantics(
                  child: TfProgressBar(
                    value: fraction,
                    semanticLabel: name,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The sheet that says what trains [stat].
Future<void> showStatDetail(
  BuildContext context,
  CharacterState character,
  RpgStat stat,
) {
  final l10n = context.l10n;
  return showTfSheet<void>(
    context,
    dismissLabel: l10n.rpgStatClose,
    title: statName(l10n, stat),
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final p = statProgress(character.statXp(stat));
      return Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.rpgStatLevelXp(
                character.statLevelOf(stat),
                character.statXp(stat),
              ),
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: TfSpacing.s2),
            Text(l10n.rpgStatToNext(p.current, p.needed)),
            const SizedBox(height: TfSpacing.s4),
            Text(l10n.rpgStatDetailHow, style: theme.textTheme.titleSmall),
            const SizedBox(height: TfSpacing.s2),
            Text(statBlurb(l10n, stat)),
            const SizedBox(height: TfSpacing.s2),
            Text(statRules(l10n, stat)),
            const SizedBox(height: TfSpacing.s5),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TfButton.secondary(
                label: l10n.rpgStatClose,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
          ],
        ),
      );
    },
  );
}

// ── hard mode ─────────────────────────────────────────────────────────────

class HardModeSection extends ConsumerWidget {
  const HardModeSection({super.key});

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    bool wanted,
  ) async {
    final l10n = context.l10n;
    final ok = await showTfConfirmDialog(
      context,
      title: wanted ? l10n.rpgHardOnTitle : l10n.rpgHardOffTitle,
      message: wanted
          ? l10n.rpgHardOnBody(XpTable.hardModePenalty)
          : l10n.rpgHardOffBody,
      confirmLabel: wanted ? l10n.rpgHardOnConfirm : l10n.rpgHardOffConfirm,
      cancelLabel: l10n.rpgHardCancel,
    );
    if (!ok || !context.mounted) return;
    await runWrite(
      context,
      ref,
      where: 'rpg.hardMode',
      message: l10n.rpgHardFailed,
      write: () async {
        if (!await setHardMode(ref, enabled: wanted)) {
          throw StateError('hard mode was not written');
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final state = ref.watch(characterProvider);
    return Column(
      key: const ValueKey('rpg-hard-mode'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.rpgHardHeading),
        state.when(
          skipLoadingOnReload: true,
          loading: () => sectionLoading(context, rows: 2),
          error: (_, __) => sectionError(
            context,
            onRetry: () => ref.invalidate(characterProvider),
          ),
          data: (character) {
            final hard = character.hardMode;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TfToggle(
                  key: const ValueKey('rpg-hard-switch'),
                  value: hard.enabled,
                  label: l10n.rpgHardSwitch,
                  onChanged: (v) => _toggle(context, ref, v),
                ),
                const SizedBox(height: TfSpacing.s2),
                Text(
                  hard.enabled ? l10n.rpgHardOnSummary : l10n.rpgHardOffSummary,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: c.textSecondary),
                ),
                if (hard.enabled) ...[
                  const SizedBox(height: TfSpacing.s3),
                  Text(
                    l10n.rpgHardLives(hard.lives),
                    key: const ValueKey('rpg-lives'),
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    l10n.rpgHardStreak(hard.cleanDayStreak),
                    key: const ValueKey('rpg-clean-streak'),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

// ── counts and the other sections ─────────────────────────────────────────

class SummarySection extends ConsumerWidget {
  const SummarySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final state = ref.watch(characterSummaryProvider);
    return Column(
      key: const ValueKey('rpg-summary'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        state.when(
          skipLoadingOnReload: true,
          loading: () => sectionLoading(context, rows: 2),
          error: (_, __) => sectionError(
            context,
            onRetry: () => ref.invalidate(characterSummaryProvider),
          ),
          data: (s) {
            final season = s.season;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (season != null) ...[
                  Text(
                    l10n.rpgSeasonHeading(season.window.number),
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    l10n.rpgSeasonLine(season.xpEarned, season.daysRemaining),
                    key: const ValueKey('rpg-season-line'),
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: c.textSecondary),
                  ),
                ] else
                  Text(
                    l10n.rpgSeasonNone,
                    key: const ValueKey('rpg-season-none'),
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: c.textSecondary),
                  ),
                const SizedBox(height: TfSpacing.s3),
                Text(
                  l10n.rpgSummaryCards(s.cardsOwned, cardCatalogue.length),
                  key: const ValueKey('rpg-cards-count'),
                ),
                Text(
                  l10n.rpgSummaryBadges(s.badgesOwned, badgeCatalogue.length),
                  key: const ValueKey('rpg-badges-count'),
                ),
                Text(l10n.rpgSummaryShields(s.shields)),
                Text(l10n.rpgSummaryCombo(s.combo)),
              ],
            );
          },
        ),
        const SizedBox(height: TfSpacing.s4),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.secondary(
              key: const ValueKey('rpg-go-cards'),
              label: l10n.rpgSeeCards,
              onPressed: () => const RpgRoute(ProgressionTab.cards).go(context),
            ),
            TfButton.secondary(
              key: const ValueKey('rpg-go-badges'),
              label: l10n.rpgSeeBadges,
              onPressed: () =>
                  const RpgRoute(ProgressionTab.achievements).go(context),
            ),
            TfButton.secondary(
              key: const ValueKey('rpg-go-program'),
              label: l10n.rpgSeeProgram,
              onPressed: () =>
                  const RpgRoute(ProgressionTab.program).go(context),
            ),
            TfButton.secondary(
              key: const ValueKey('rpg-go-seasons'),
              label: l10n.rpgSeeSeasons,
              onPressed: () =>
                  const RpgRoute(ProgressionTab.seasons).go(context),
            ),
          ],
        ),
      ],
    );
  }
}

// ── recent XP ─────────────────────────────────────────────────────────────

String _awardText(BuildContext context, AwardRecord r) {
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toString();
  final date = DateFormat.MMMd(locale).format(dateTimeOf(r.occurredOn));
  final xp = r.kind.isDeduction ? -r.xp : r.xp;
  return l10n.rpgAwardRow(awardKindName(l10n, r.kind), xp, date);
}

class _AwardLine extends StatelessWidget {
  const _AwardLine({required this.record});

  final AwardRecord record;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final locale = Localizations.localeOf(context).toString();
    final date = DateFormat.MMMd(locale).format(dateTimeOf(record.occurredOn));
    final loss = record.kind.isDeduction;
    return Semantics(
      container: true,
      label: _awardText(context, record),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s4,
          children: [
            Text(
              awardKindName(l10n, record.kind),
              style: theme.textTheme.bodyMedium,
            ),
            Text(
              loss ? l10n.rpgXpLoss(record.xp) : l10n.rpgXpGain(record.xp),
              style: theme.textTheme.titleSmall,
            ),
            Text(
              date,
              style:
                  theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class RecentSection extends ConsumerWidget {
  const RecentSection({super.key});

  static const int _shown = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final state = ref.watch(recentAwardsProvider);
    return Column(
      key: const ValueKey('rpg-recent'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.rpgRecentHeading),
        state.when(
          skipLoadingOnReload: true,
          loading: () => sectionLoading(context, rows: 3),
          error: (_, __) => sectionError(
            context,
            onRetry: () => ref.invalidate(recentAwardsProvider),
          ),
          data: (records) {
            if (records.isEmpty) {
              return Text(
                l10n.rpgRecentEmpty,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: c.textSecondary),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final r in records.take(_shown)) _AwardLine(record: r),
                if (records.length > _shown)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TfButton.tertiary(
                      key: const ValueKey('rpg-history'),
                      label: l10n.rpgHistoryOpen,
                      onPressed: () => _openHistory(context, records),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  void _openHistory(BuildContext context, List<AwardRecord> records) {
    final l10n = context.l10n;
    showTfSheet<void>(
      context,
      dismissLabel: l10n.rpgStatClose,
      title: l10n.rpgHistoryOpen,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
        ),
        child: ListView(
          padding: const EdgeInsets.all(TfSpacing.s5),
          children: [
            if (records.isEmpty) Text(l10n.rpgHistoryEmpty),
            for (final r in records) _AwardLine(record: r),
          ],
        ),
      ),
    );
  }
}

// ── celebrations switch ───────────────────────────────────────────────────

class CelebrationsSection extends ConsumerWidget {
  const CelebrationsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final enabled =
        ref.watch(celebrationsEnabledProvider).asData?.value ?? true;
    return Column(
      key: const ValueKey('rpg-celebrations'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(l10n.rpgCelebrationsHeading),
        TfToggle(
          key: const ValueKey('rpg-celebrations-switch'),
          value: enabled,
          label: l10n.rpgCelebrationsSwitch,
          onChanged: (v) => runWrite(
            context,
            ref,
            where: 'rpg.celebrations',
            message: l10n.rpgCelebrationsFailed,
            write: () => ref.read(celebrationsEnabledProvider.notifier).set(v),
          ),
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(
          l10n.rpgCelebrationsHelp,
          style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}
