/// The burnout indicator card: workload against rest, as of today (S-40 hub,
/// S-45 report).
///
/// The level is always written as words with its percentage; the bar is a
/// picture of the same number. An input with no data says "No data yet" and
/// stays out of the total, and with too few inputs the card says what it needs
/// instead of showing a level.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'wellbeing_model.dart';
import 'wellbeing_providers.dart';
import 'wellness_widgets.dart';

String burnoutLevelName(AppLocalizations l10n, BurnoutLevel level) =>
    switch (level) {
      BurnoutLevel.low => l10n.wbrLevelLow,
      BurnoutLevel.moderate => l10n.wbrLevelModerate,
      BurnoutLevel.high => l10n.wbrLevelHigh,
      BurnoutLevel.critical => l10n.wbrLevelCritical,
    };

String _advice(AppLocalizations l10n, BurnoutLevel level) => switch (level) {
      BurnoutLevel.low => l10n.wbrAdviceLow,
      BurnoutLevel.moderate => l10n.wbrAdviceModerate,
      BurnoutLevel.high => l10n.wbrAdviceHigh,
      BurnoutLevel.critical => l10n.wbrAdviceCritical,
    };

String _factorName(AppLocalizations l10n, BurnoutFactorKind kind) =>
    switch (kind) {
      BurnoutFactorKind.overdue => l10n.wbrFactorOverdue,
      BurnoutFactorKind.mood => l10n.wbrFactorMood,
      BurnoutFactorKind.sleep => l10n.wbrFactorSleep,
      BurnoutFactorKind.focus => l10n.wbrFactorFocus,
    };

String _factorNeeds(AppLocalizations l10n, BurnoutFactorKind kind) =>
    switch (kind) {
      BurnoutFactorKind.overdue => l10n.wbrFactorOverdue,
      BurnoutFactorKind.mood => l10n.wbrNeedsMood,
      BurnoutFactorKind.sleep => l10n.wbrNeedsSleep,
      BurnoutFactorKind.focus => l10n.wbrNeedsFocus,
    };

String _factorDetail(AppLocalizations l10n, BurnoutFactor f) {
  if (!f.hasData) return l10n.wbrNoData;
  return switch (f.kind) {
    BurnoutFactorKind.overdue => l10n.wbrDetailOverdue(f.count ?? 0),
    BurnoutFactorKind.mood =>
      l10n.wbrDetailMood((f.average ?? 0).toStringAsFixed(1)),
    BurnoutFactorKind.sleep =>
      l10n.wbrDetailSleep((f.average ?? 0).toStringAsFixed(1)),
    BurnoutFactorKind.focus => l10n.wbrDetailFocus(f.count ?? 0),
  };
}

String _scoreName(AppLocalizations l10n, int score) => switch (score) {
      0 => l10n.wbrScoreFine,
      1 => l10n.wbrScoreMild,
      2 => l10n.wbrScoreStrained,
      _ => l10n.wbrScorePoor,
    };

/// The card, reading [burnoutProvider] on its own so that a failure here never
/// blanks another card.
class BurnoutCard extends ConsumerWidget {
  const BurnoutCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return WellnessCard(
      title: l10n.wbrBurnoutTitle,
      child: CardBody<BurnoutIndicator>(
        value: ref.watch(burnoutProvider),
        name: l10n.wbrBurnoutName,
        onRetry: () => ref.invalidate(burnoutProvider),
        data: (b) => BurnoutBody(indicator: b),
      ),
    );
  }
}

class BurnoutBody extends StatelessWidget {
  const BurnoutBody({super.key, required this.indicator});

  final BurnoutIndicator indicator;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final level = indicator.level;
    final risk = indicator.riskPercent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (level == null) ...[
          Text(
            key: const ValueKey('burnout-insufficient'),
            l10n.wbrNotEnough,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: TfSpacing.s2),
          for (final kind in indicator.missing)
            if (kind != BurnoutFactorKind.overdue)
              Padding(
                padding: const EdgeInsets.only(top: TfSpacing.s1),
                child: Text(
                  _factorNeeds(l10n, kind),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ),
        ] else ...[
          Semantics(
            liveRegion: true,
            child: Text(
              key: const ValueKey('burnout-level'),
              burnoutLevelName(l10n, level),
              style: theme.textTheme.titleLarge,
            ),
          ),
          Text(
            l10n.wbrRiskValue(risk!),
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: TfSpacing.s3),
          TfProgressBar(
            value: risk / 100,
            semanticLabel: l10n.wbrRiskValue(risk),
          ),
          const SizedBox(height: TfSpacing.s3),
          Text(_advice(l10n, level), style: theme.textTheme.bodyMedium),
          const SizedBox(height: TfSpacing.s2),
          Text(
            key: const ValueKey('burnout-balance'),
            l10n.wbrBalance(indicator.balanceScore!),
            style: theme.textTheme.labelLarge,
          ),
        ],
        const SizedBox(height: TfSpacing.s4),
        for (final f in indicator.factors)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s2),
            child: Semantics(
              container: true,
              label: f.hasData
                  ? l10n.wbrFactorRow(
                      _factorName(l10n, f.kind),
                      _factorDetail(l10n, f),
                      _scoreName(l10n, f.score!),
                    )
                  : l10n.wbrFactorNoData(_factorName(l10n, f.kind)),
              excludeSemantics: true,
              child: Wrap(
                spacing: TfSpacing.s3,
                runSpacing: TfSpacing.s1,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(
                    !f.hasData
                        ? Icons.remove
                        : f.score == 0
                            ? Icons.check
                            : Icons.warning_amber,
                    size: TfIcons.inline,
                    color: !f.hasData
                        ? c.textMuted
                        : f.score == 0
                            ? c.successText
                            : c.warningText,
                  ),
                  Text(
                    _factorName(l10n, f.kind),
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    _factorDetail(l10n, f),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  if (f.hasData)
                    Text(
                      _scoreName(l10n, f.score!),
                      style: theme.textTheme.labelMedium,
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
