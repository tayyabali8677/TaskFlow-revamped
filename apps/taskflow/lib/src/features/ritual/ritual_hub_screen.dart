/// The daily rituals (S-05): a selector of the morning, evening and weekly
/// flows, each with its done mark, and the chosen flow below.
///
/// Switching flow keeps every draft: each flow stores what was typed and its
/// step as it goes (see `DailyRitualFlow`), and the field that is being left
/// writes its last words as it is torn down.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../calendar/calendar_providers.dart' show weekStartProvider;
import '../review/review_providers.dart';
import 'evening_flow.dart';
import 'morning_flow.dart';
import 'ritual_providers.dart';
import 'weekly_flow.dart';

/// Widest the hub grows.
const double _maxWidth = 900;

class RitualHubScreen extends ConsumerStatefulWidget {
  const RitualHubScreen({super.key, this.link});

  final RitualRoute? link;

  @override
  ConsumerState<RitualHubScreen> createState() => _RitualHubScreenState();
}

class _RitualHubScreenState extends ConsumerState<RitualHubScreen> {
  RitualKind? _kind;

  RitualKind _current() =>
      _kind ??
      widget.link?.kind ??
      ref.read(ritualKindProvider) ??
      defaultKind(ref.read(clockProvider)());

  void _choose(RitualKind kind) {
    setState(() => _kind = kind);
    ref.read(ritualKindProvider.notifier).choose(kind);
  }

  @override
  void didUpdateWidget(RitualHubScreen old) {
    super.didUpdateWidget(old);
    // A new link (the Today card) picks the flow it names.
    if (widget.link?.kind != old.link?.kind && widget.link?.kind != null) {
      _kind = widget.link!.kind;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final today = ref.watch(todayProvider);
    final kind = _current();
    final week = WeekRange.containing(
      today,
      weekStart: ref.watch(weekStartProvider),
    );
    final morningDone = ref
            .watch(ritualRowProvider((kind: morningKind, date: today)))
            .value
            ?.isComplete ??
        false;
    final eveningDone = ref
            .watch(ritualRowProvider((kind: eveningKind, date: today)))
            .value
            ?.isComplete ??
        false;
    final weeklyDone =
        ref.watch(reviewRowProvider(week.key)).value?.isComplete ?? false;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;

    String name(RitualKind k, bool done) {
      final base = switch (k) {
        RitualKind.morning => l10n.ritualSegmentMorning,
        RitualKind.evening => l10n.ritualSegmentEvening,
        RitualKind.weekly => l10n.ritualSegmentWeekly,
      };
      return done ? l10n.ritualSegmentDone(base) : base;
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey('ritual-hub'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s8),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s4,
              runSpacing: TfSpacing.s3,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.ritualTitle,
                        style: theme.textTheme.headlineLarge,
                      ),
                    ),
                    Text(
                      l10n.ritualTagline,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
                TfButton.tertiary(
                  label: l10n.ritualOpenReview,
                  onPressed: () => const WeeklyReviewRoute().go(context),
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s5),
            TfSegmentedControl<RitualKind>(
              semanticLabel: l10n.ritualSelectorLabel,
              value: kind,
              onChanged: _choose,
              segments: [
                TfSegment(
                  value: RitualKind.morning,
                  label: name(RitualKind.morning, morningDone),
                ),
                TfSegment(
                  value: RitualKind.evening,
                  label: name(RitualKind.evening, eveningDone),
                ),
                TfSegment(
                  value: RitualKind.weekly,
                  label: name(RitualKind.weekly, weeklyDone),
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s5),
            switch (kind) {
              RitualKind.morning => MorningFlow(
                  key: const ValueKey('flow-morning'),
                  date: today,
                ),
              RitualKind.evening => EveningFlow(
                  key: const ValueKey('flow-evening'),
                  date: today,
                ),
              RitualKind.weekly =>
                const WeeklyFlow(key: ValueKey('flow-weekly')),
            },
          ],
        ),
      ),
    );
  }
}
