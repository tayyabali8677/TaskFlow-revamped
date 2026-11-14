/// Repeating tasks (S-18, with the rule-level view of S-20): every rule with its
/// task title, a plain summary, the next occurrence, paused or ended state and
/// its actions (edit, pause or resume, delete).
///
/// Occurrences themselves live in the Today, Upcoming and Tasks lists; this
/// screen manages the rules that produce them.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../../shell/android_shell.dart' show androidFabSize;
import '../../shell/page_column.dart';
import '../projects/entity_menu.dart';
import 'occurrence_model.dart';
import 'occurrence_providers.dart';
import 'recurrence_actions.dart';
import 'recurrence_form.dart';
import 'rule_text.dart';

class RecurrenceScreen extends ConsumerWidget {
  const RecurrenceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final g = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final bottom = width < 600
        ? androidFabSize + TfSpacing.s6 + TfSpacing.s5
        : TfSpacing.s7;
    final series = ref.watch(recurrenceSeriesProvider);

    return PageColumn(
      child: ListView(
        key: const ValueKey('recurrence'),
        padding: EdgeInsets.fromLTRB(g, g, g, bottom),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: TfSpacing.s4,
            runSpacing: TfSpacing.s3,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.recurrenceTitle,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
              IntrinsicWidth(
                child: TfButton.primary(
                  key: const ValueKey('rules-new'),
                  label: l10n.rruleListNew,
                  onPressed: () => openRecurrenceForm(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s5),
          ErrorBoundary<List<RecurrenceSeries>>(
            value: series,
            level: ErrorBoundaryLevel.component,
            reportAs: 'RecurrenceScreen',
            onRetry: () => ref.invalidate(recurrenceSeriesProvider),
            loading: (context) =>
                TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 4),
            data: (context, all) {
              if (all.isEmpty) {
                return TfEmptyState.firstUse(
                  icon: TfIcons.recurring,
                  title: l10n.rruleListEmptyTitle,
                  message: l10n.rruleListEmpty,
                  actionLabel: l10n.rruleListNew,
                  onAction: () => openRecurrenceForm(context),
                );
              }
              final sorted = [...all]..sort(_byNext(ref.watch(todayProvider)));
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final s in sorted)
                    _RuleRow(key: ValueKey('rule-${s.entry.id}'), series: s),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  /// Active rules by next date, then paused and ended ones, then by title.
  Comparator<RecurrenceSeries> _byNext(LocalDate today) {
    final next = <String, LocalDate?>{};
    LocalDate? nextOf(RecurrenceSeries s) => next.putIfAbsent(
          s.entry.id,
          () => nextOccurrence(s, today)?.effectiveDate,
        );
    return (a, b) {
      final na = nextOf(a);
      final nb = nextOf(b);
      if (na != null && nb != null) {
        final d = na.compareTo(nb);
        if (d != 0) return d;
      } else if (na != null) {
        return -1;
      } else if (nb != null) {
        return 1;
      }
      return a.template.title.toLowerCase().compareTo(
            b.template.title.toLowerCase(),
          );
    };
  }
}

class _RuleRow extends ConsumerWidget {
  const _RuleRow({super.key, required this.series});

  final RecurrenceSeries series;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayProvider);
    final locale = Localizations.localeOf(context).toString();
    final entry = series.entry;
    final rule = entry.rule;
    final title = series.template.title;
    final next = nextOccurrence(series, today);
    final hasEnd = rule.endDate != null || rule.totalOccurrences != null;
    final ended = !entry.isPaused && hasEnd && next == null;
    final state = entry.isPaused
        ? TfRecurrenceState.paused
        : ended
            ? TfRecurrenceState.ended
            : TfRecurrenceState.active;
    final changed = series.overrides.length;
    final narrow = MediaQuery.sizeOf(context).width < 600;

    final nextText = switch ((next, state)) {
      (final n?, _) => l10n.rruleListNext(shortDate(locale, n.effectiveDate)),
      (_, TfRecurrenceState.active) => l10n.rruleListNoNext,
      _ => null,
    };
    final overrideText = next != null && next.isRescheduled
        ? l10n.rruleListMovedFrom(shortDate(locale, next.scheduledDate))
        : null;

    void edit() => openRecurrenceForm(context, taskId: entry.taskId);
    void togglePause() => setSeriesPaused(
          context,
          ref,
          entry,
          title: title,
          paused: !entry.isPaused,
        );
    void openTask() => TaskDetailRoute(entry.taskId).go(context);
    void stop() => stopRepeatingFlow(
          context,
          ref,
          ruleId: entry.id,
          title: title,
        );
    void delete() => deleteSeriesFlow(
          context,
          ref,
          taskId: entry.taskId,
          title: title,
        );

    List<TfMenuEntry> menu() => [
          TfMenuItem(
            label: l10n.rruleMenuEdit,
            icon: TfIcons.edit,
            onSelected: edit,
          ),
          TfMenuItem(
            label: l10n.rstopOpenTask,
            onSelected: openTask,
          ),
          TfMenuItem(
            label: entry.isPaused ? l10n.rruleMenuResume : l10n.rruleMenuPause,
            icon: entry.isPaused ? TfIcons.resume : TfIcons.pause,
            onSelected: togglePause,
          ),
          TfMenuItem(
            label: l10n.rstopMenu,
            icon: TfIcons.recurring,
            onSelected: stop,
          ),
          const TfMenuDivider(),
          TfMenuItem(
            label: l10n.rruleMenuDelete,
            icon: TfIcons.delete,
            destructive: true,
            onSelected: delete,
          ),
        ];

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TfInteractive(
                onActivate: edit,
                builder: (context, interaction) => Semantics(
                  button: true,
                  label: l10n.rruleListEditLabel(title),
                  excludeSemantics: true,
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: text.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: TfSpacing.s2),
                        TfRecurrenceSummary(
                          summary: ruleDescription(l10n, rule, locale: locale),
                          state: state,
                          stateLabel: switch (state) {
                            TfRecurrenceState.paused => l10n.rruleListPaused,
                            TfRecurrenceState.ended => l10n.rruleListEnded,
                            TfRecurrenceState.active => null,
                          },
                          nextText: nextText,
                          overrideText: overrideText,
                        ),
                        if (changed > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: TfSpacing.s2),
                            child: Text(
                              l10n.rruleListChanged(changed),
                              style: text.bodySmall?.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: TfSpacing.s3),
            if (!narrow && !ended) ...[
              IntrinsicWidth(
                child: TfButton.tertiary(
                  key: ValueKey('rule-pause-${entry.id}'),
                  label: entry.isPaused
                      ? l10n.rruleMenuResume
                      : l10n.rruleMenuPause,
                  onPressed: togglePause,
                ),
              ),
              const SizedBox(width: TfSpacing.s2),
            ],
            EntityMenuButton(
              label: l10n.rruleListActionsLabel(title),
              entriesBuilder: menu,
              sheetTitle: title,
            ),
          ],
        ),
      ),
    );
  }
}
