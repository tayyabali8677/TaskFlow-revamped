/// The lead card (P12-T01, P12-T08): the day's one number in the palette's
/// numerals face inside a segmented ring (one segment per item), what it
/// means in words, the next timed entry, and a row of compact counts. Not a
/// row of identical stat cards, no quote, no sparkle.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../l10n/format_scope.dart';
import '../../../l10n/l10n.dart';
import '../../calendar/calendar_labels.dart' show clockTime;
import '../../focus/focus_stats_providers.dart';
import '../../onboarding/modules.dart';
import '../../onboarding/onboarding_providers.dart';
import '../dashboard_model.dart';
import '../today_board_providers.dart';
import 'panel_frame.dart';

class SummaryPanel extends ConsumerWidget {
  const SummaryPanel({super.key, this.compact = false});

  /// Simple: the number and its ring, without the counts.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = TfColorSet.of(context);
    return DecoratedBox(
      key: const ValueKey('today-lead'),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: _leadOrState(context, ref),
      ),
    );
  }

  Widget _leadOrState(BuildContext context, WidgetRef ref) {
    final lead = ref.watch(todayLeadProvider);
    // The task list below names a failure and offers the retry; the lead
    // only says its numbers are missing, so one failure is one message.
    if (lead.hasError && !lead.hasValue) {
      return PanelMessage(context.l10n.tdashLeadUnavailable);
    }
    return ErrorBoundary<TodayLead>(
      value: lead,
      level: ErrorBoundaryLevel.component,
      reportAs: 'TodayLead',
      loading: (_) => const PanelLoading(),
      data: (context, lead) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _Lead(lead: lead),
          if (!compact) ...[
            const SizedBox(height: TfSpacing.s4),
            _Chips(lead: lead),
          ],
        ],
      ),
    );
  }
}

class _Lead extends StatelessWidget {
  const _Lead({required this.lead});

  final TodayLead lead;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final format = TfFormatScope.of(context);
    final (int figure, String caption) = switch (lead.kind) {
      TodayLeadKind.left => (lead.open, l10n.tdashLeadLeft(lead.open)),
      TodayLeadKind.allDone => (lead.done, l10n.tdashLeadAllDone),
      TodayLeadKind.clear => (0, l10n.tdashLeadClear),
    };
    final next = lead.nextStartMinute;
    final ring = TfSegmentedRing(
      key: const ValueKey('today-lead-ring'),
      done: lead.done,
      total: lead.total,
      size: 96,
      semanticLabel: l10n.tdashRingLabel(lead.done, lead.total),
      // The scoreboard figure: the palette's numerals face (Etch's Big
      // Shoulders, the body face elsewhere), tabular, left to right.
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Text(
          format.formatInt(figure),
          key: const ValueKey('today-lead-figure'),
          style: TfTextStyles.numerals(context, size: 36, color: c.textPrimary)
              .copyWith(height: 1),
        ),
      ),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          container: true,
          label: lead.kind == TodayLeadKind.left
              ? l10n.tdashLeadSemantics(figure, caption)
              : caption,
          excludeSemantics: true,
          child: Text(caption, style: text.titleMedium),
        ),
        if (next != null) ...[
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.tdashLeadNext(
              clockTime(next),
              lead.nextTitle ?? l10n.calFocusUntitled,
            ),
            style: text.bodyMedium?.copyWith(color: c.textSecondary),
          ),
        ],
      ],
    );
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: TfSpacing.s5,
      runSpacing: TfSpacing.s3,
      children: [ring, words],
    );
  }
}

/// The quiet counts: a word and a figure each, never a colour alone.
class _Chips extends ConsumerWidget {
  const _Chips({required this.lead});

  final TodayLead lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final modules =
        ref.watch(moduleSelectionProvider).asData?.value ?? ModuleSelection.all;
    return Semantics(
      container: true,
      label: l10n.tdashChipsLabel,
      explicitChildNodes: true,
      child: Wrap(
        spacing: TfSpacing.s3,
        runSpacing: TfSpacing.s3,
        children: [
          if (lead.overdue > 0)
            _Chip(
              icon: TfIcons.overdue,
              iconColor: c.dangerText,
              text: l10n.tdashChipOverdue(lead.overdue),
            ),
          _Chip(
            icon: TfIcons.check,
            iconColor: c.successText,
            text: l10n.tdashChipDone(lead.done),
          ),
          if (modules.isEnabled(AppModule.focus)) const _FocusChip(),
          if (modules.isEnabled(AppModule.calendar)) const _PlannedChip(),
        ],
      ),
    );
  }
}

class _FocusChip extends ConsumerWidget {
  const _FocusChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seconds = ref.watch(focusTodayTotalsProvider).value?.workSeconds;
    if (seconds == null) return const SizedBox.shrink();
    return _Chip(
      icon: TfIcons.timerStart,
      iconColor: TfColorSet.of(context).textSecondary,
      text: context.l10n.tdashChipFocus(seconds ~/ 60),
    );
  }
}

class _PlannedChip extends ConsumerWidget {
  const _PlannedChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(todayScheduleProvider).value;
    if (entries == null) return const SizedBox.shrink();
    return _Chip(
      icon: TfIcons.timeOfDay,
      iconColor: TfColorSet.of(context).textSecondary,
      text: context.l10n.tdashChipPlanned(entries.length),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icon,
    required this.iconColor,
    required this.text,
  });

  final IconData icon;
  final Color iconColor;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: TfSize.s),
      padding: const EdgeInsetsDirectional.only(
        start: TfSpacing.s3,
        end: TfSpacing.s4,
      ),
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(TfSize.s / 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(icon, size: TfIcons.inline, color: iconColor),
          ),
          const SizedBox(width: TfSpacing.s2),
          Flexible(
            child: Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
