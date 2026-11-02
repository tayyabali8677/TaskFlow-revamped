/// How much of the day is planned (S-06): a label, a figure and what it is
/// compared with, a bar for the proportion, and plain sentences when the day is
/// over-committed, double-booked or asks more peak time than exists. No ring,
/// no row of stat cards (docs/design/README.md).
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart';
import 'plan_model.dart';

class CapacitySummary extends StatelessWidget {
  const CapacitySummary({super.key, required this.capacity});

  final PlanCapacity capacity;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final planned = durationText(l10n, capacity.scheduledMinutes);
    final available = durationText(l10n, capacity.availableMinutes);
    final window = rangeText(l10n, planWindowStart, planWindowEnd);
    final remaining = capacity.remainingMinutes;
    final peakOver = capacity.overCommittedIn(EnergyLevel.peak);

    return Column(
      key: const ValueKey('plan-capacity'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child:
              Text(l10n.planCapacityTitle, style: theme.textTheme.labelLarge),
        ),
        const SizedBox(height: TfSpacing.s1),
        Text(
          l10n.planCapacityLine(planned, available),
          style: theme.textTheme.titleMedium,
        ),
        Text(
          l10n.planCapacityWindow(window),
          style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s3),
        TfProgressBar(
          semanticLabel: l10n.planCapacityBar(planned, available),
          value: capacity.utilisation.clamp(0.0, 1.0).toDouble(),
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(
          remaining >= 0
              ? l10n.planCapacityFree(durationText(l10n, remaining))
              : l10n.planCapacityOver(durationText(l10n, -remaining)),
          style: theme.textTheme.bodyMedium,
        ),
        if (capacity.isOverCommitted) ...[
          const SizedBox(height: TfSpacing.s3),
          TfBanner(
            kind: TfBannerKind.warning,
            title: l10n.planOverCommittedTitle,
            message: l10n.planOverCommitted(
              durationText(l10n, capacity.scheduledMinutes),
              durationText(l10n, capacity.availableMinutes),
            ),
          ),
        ],
        if (capacity.hasDoubleBooking) ...[
          const SizedBox(height: TfSpacing.s3),
          Text(
            l10n.planDoubleBooked(durationText(l10n, capacity.overlapMinutes)),
            style: theme.textTheme.bodyMedium,
          ),
        ],
        if (peakOver > 0) ...[
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.planPeakOver(
              durationText(
                l10n,
                capacity.scheduledByLevel[EnergyLevel.peak] ?? 0,
              ),
              durationText(
                l10n,
                capacity.availableByLevel[EnergyLevel.peak] ?? 0,
              ),
            ),
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}
