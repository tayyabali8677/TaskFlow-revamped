/// The rules list (S-79): every rule with what it does in words, whether it is
/// on, how often it ran, when it last ran and how that went; a banner for a
/// rule that keeps failing; create, enable, disable, edit, test, duplicate,
/// reorder, view logs and delete (with a guarded Undo).
///
/// "Rule health" is defined, not decorated: it is the outcome of the rule's
/// last five runs (`RuleRunStats`), and a rule whose last three runs all
/// failed is called out above the list, not left to the log.
///
/// A computer gets a table (columns, inline switches); a phone gets cards.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/providers.dart';
import '../../di/rpg_providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../projects/undo_toaster.dart';
import '../tasks/form/form_providers.dart' show formProjectsProvider;
import 'automation_data.dart';
import 'automation_labels.dart';
import 'automation_tabs.dart';
import 'rule_templates.dart';
import 'rule_test.dart';

/// From this width a computer shows the table.
const double ruleTableBreakpoint = 900;

class RulesTab extends ConsumerWidget {
  const RulesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final data = ref.watch(rulesDataProvider);
    return ErrorBoundary<RulesData>(
      value: data,
      level: ErrorBoundaryLevel.component,
      reportAs: 'AutomationRules',
      onRetry: () => ref.invalidate(rulesDataProvider),
      loading: (_) => TfSkeletonList(
        semanticLabel: l10n.commonLoading,
        rows: 4,
        twoLines: true,
      ),
      data: (context, d) => d.lines.isEmpty ? const _Empty() : _Rules(data: d),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TfEmptyState.firstUse(
          icon: TfIcons.destination[TfDestination.automations]!,
          title: l10n.autoEmptyTitle,
          message: l10n.autoEmptyBody,
          actionLabel: l10n.autoNewRule,
          onAction: () => const RuleBuilderRoute().go(context),
        ),
        const SizedBox(height: TfSpacing.s5),
        Text(l10n.autoEmptyExamples, style: theme.textTheme.titleSmall),
        const SizedBox(height: TfSpacing.s3),
        for (final t in ruleTemplates)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s3),
            child: _TemplateTile(template: t),
          ),
      ],
    );
  }
}

class _TemplateTile extends StatelessWidget {
  const _TemplateTile({required this.template});

  final RuleTemplate template;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final draft = template.build(l10n);
    return TfInteractive(
      key: ValueKey('template-${template.key}'),
      onActivate: () => RuleBuilderRoute(template: template.key).go(context),
      builder: (context, state) => Container(
        padding: const EdgeInsets.all(TfSpacing.s4),
        decoration: BoxDecoration(
          color: state.hovered ? c.surfaceSubtle : c.surface,
          border: Border.all(color: c.borderDivider),
          borderRadius: BorderRadius.circular(TfRadius.md),
          boxShadow: tfFocusRing(c, focused: state.focused),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(template.title(l10n), style: theme.textTheme.bodyMedium),
            const SizedBox(height: 2),
            Text(
              ruleSummary(
                l10n,
                AutomationRule(
                  id: template.key,
                  name: draft.name,
                  trigger: draft.trigger,
                  conditions: draft.conditions,
                  actions: draft.actions,
                ),
              ),
              style:
                  theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _Rules extends ConsumerWidget {
  const _Rules({required this.data});

  final RulesData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final wide = !tfIsTouchPlatform(context) &&
        MediaQuery.sizeOf(context).width >= ruleTableBreakpoint;
    final failing = data.failingRepeatedly;
    final projects = ref.watch(formProjectsProvider).asData?.value ?? const [];
    String projectName(String id) {
      for (final p in projects) {
        if (p.id == id) return p.name;
      }
      return id;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s4,
          runSpacing: TfSpacing.s3,
          children: [
            Text(
              l10n.autoRulesCounts(data.activeCount, data.recentFailures),
              key: const ValueKey('rules-counts'),
              style:
                  theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
            ),
            IntrinsicWidth(
              child: TfButton.primary(
                key: const ValueKey('rule-new'),
                label: l10n.autoNewRule,
                onPressed: () => const RuleBuilderRoute().go(context),
              ),
            ),
          ],
        ),
        for (final f in failing) ...[
          const SizedBox(height: TfSpacing.s4),
          TfBanner(
            key: ValueKey('failing-${f.rule.id}'),
            kind: TfBannerKind.error,
            title: l10n.autoFailingTitle(f.rule.name),
            message: l10n.autoFailingBody,
            actionLabel: l10n.autoViewLogs,
            onAction: () => _showLogs(ref, f.rule.id),
          ),
        ],
        const SizedBox(height: TfSpacing.s4),
        if (wide) _TableHeader(),
        for (var i = 0; i < data.lines.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s3),
            child: _RuleRow(
              key: ValueKey('rule-${data.lines[i].rule.id}'),
              line: data.lines[i],
              index: i,
              count: data.lines.length,
              all: data,
              wide: wide,
              projectName: projectName,
            ),
          ),
      ],
    );
  }
}

void _showLogs(WidgetRef ref, String ruleId) {
  ref.read(logFilterProvider.notifier).setRule(ruleId);
  ref.read(automationTabProvider.notifier).select(AutomationTab.logs);
}

class _TableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: TfColorSet.of(context).textSecondary,
        );
    Widget cell(String t, int flex) =>
        Expanded(flex: flex, child: Text(t, style: style));
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TfSpacing.s4,
        0,
        TfSpacing.s4,
        TfSpacing.s2,
      ),
      child: Row(
        children: [
          cell(l10n.autoColRule, 6),
          cell(l10n.autoColRuns, 1),
          cell(l10n.autoColLastRun, 3),
          cell(l10n.autoColHealth, 2),
        ],
      ),
    );
  }
}

class _RuleRow extends ConsumerWidget {
  const _RuleRow({
    super.key,
    required this.line,
    required this.index,
    required this.count,
    required this.all,
    required this.wide,
    required this.projectName,
  });

  final RuleLine line;
  final int index;
  final int count;
  final RulesData all;
  final bool wide;
  final String Function(String) projectName;

  AutomationRule get rule => line.rule;

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool v) async {
    final repo = ref.read(automationRuleRepositoryProvider);
    final ok = await runWrite(
      context,
      ref,
      where: 'automation.toggle',
      write: () async => repo.update(rule.id, enabled: v),
    );
    if (!ok) throw StateError('toggle failed');
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final repo = ref.read(automationRuleRepositoryProvider);
    final toaster = UndoToaster(context, ref);
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.autoDeleteTitle(rule.name),
      message: l10n.autoDeleteBody,
      confirmLabel: l10n.autoDeleteConfirm,
      cancelLabel: l10n.autoCancel,
    );
    if (!confirmed || !context.mounted) return;
    SubtreeCounts? done;
    final ok = await runWrite(
      context,
      ref,
      where: 'automation.delete',
      write: () async => done = await repo.delete(rule.id),
    );
    if (!ok) return;
    final hlc = done!.deleteHlc!;
    toaster.show(
      message: l10n.autoDeleted(rule.name),
      debugLabel: 'automation.delete',
      undo: () async {
        try {
          await repo.restore(rule.id, expectedHlc: hlc);
        } on Object {
          throw const UndoRefused();
        }
      },
    );
  }

  Future<void> _duplicate(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final repo = ref.read(automationRuleRepositoryProvider);
    final scope = TfOverlayScope.maybeOf(context);
    final ok = await runWrite(
      context,
      ref,
      where: 'automation.duplicate',
      write: () async => repo.duplicate(rule.id),
    );
    if (ok) {
      scope?.showToast(
        TfToastData(
          message: l10n.autoDuplicated(rule.name),
          dismissLabel: l10n.commonDismiss,
        ),
      );
    }
  }

  Future<void> _move(BuildContext context, WidgetRef ref, int delta) async {
    final repo = ref.read(automationRuleRepositoryProvider);
    final ids = [for (final r in all.rules) r.id];
    final j = index + delta;
    if (j < 0 || j >= ids.length) return;
    final tmp = ids[index];
    ids[index] = ids[j];
    ids[j] = tmp;
    await runWrite(
      context,
      ref,
      where: 'automation.reorder',
      write: () => repo.reorder(ids),
    );
  }

  Future<void> _test(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final tasks = ref.read(ruleTasksProvider).asData?.value ?? const [];
    final now = ref.read(clockProvider)();
    final result = testRule(
      rule: rule,
      others: all.rules,
      tasks: tasks,
      today: LocalDate(now.year, now.month, now.day),
      now: now,
      sampleTitle: l10n.autoSampleTask,
    );
    String nameOf(String id) => all.find(id)?.rule.name ?? l10n.autoUnnamed;
    await showRuleTestDialog(context, result: result, ruleName: nameOf);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final stats = line.stats;
    final last = stats.lastRunAtMs == null
        ? l10n.autoNeverRan
        : l10n.autoLastRun(
            DateTime.fromMillisecondsSinceEpoch(stats.lastRunAtMs!),
            DateTime.fromMillisecondsSinceEpoch(stats.lastRunAtMs!),
            stats.lastStatus == RunStatus.failed
                ? l10n.autoStatusFailed
                : l10n.autoStatusSuccess,
          );
    final summary = ruleSummary(l10n, rule, projectName: projectName);
    final health = healthText(l10n, stats.health);

    final head = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TfToggle(
          key: ValueKey('rule-toggle-${rule.id}'),
          value: rule.enabled,
          label: rule.name,
          onChanged: (v) => _toggle(context, ref, v),
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(
          summary,
          key: ValueKey('rule-summary-${rule.id}'),
          style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
        ),
      ],
    );
    final actions = Wrap(
      spacing: TfSpacing.s1,
      children: [
        TfIconButton(
          key: ValueKey('rule-test-${rule.id}'),
          icon: TfIcons.timerStart,
          semanticLabel: l10n.autoTestRule(rule.name),
          onPressed: () => _test(context, ref),
        ),
        TfIconButton(
          key: ValueKey('rule-edit-${rule.id}'),
          icon: TfIcons.edit,
          semanticLabel: l10n.autoEditRule(rule.name),
          onPressed: () => RuleBuilderRoute(id: rule.id).go(context),
        ),
        TfIconButton(
          key: ValueKey('rule-duplicate-${rule.id}'),
          icon: TfIcons.merge,
          semanticLabel: l10n.autoDuplicateRule(rule.name),
          onPressed: () => _duplicate(context, ref),
        ),
        TfIconButton(
          key: ValueKey('rule-up-${rule.id}'),
          icon: TfIcons.moveUp,
          semanticLabel: l10n.autoMoveUp(rule.name),
          onPressed: index == 0 ? null : () => _move(context, ref, -1),
        ),
        TfIconButton(
          key: ValueKey('rule-down-${rule.id}'),
          icon: TfIcons.moveDown,
          semanticLabel: l10n.autoMoveDown(rule.name),
          onPressed: index == count - 1 ? null : () => _move(context, ref, 1),
        ),
        TfIconButton(
          key: ValueKey('rule-logs-${rule.id}'),
          icon: TfIcons.subtask,
          semanticLabel: l10n.autoLogsOf(rule.name),
          onPressed: () => _showLogs(ref, rule.id),
        ),
        TfIconButton(
          key: ValueKey('rule-delete-${rule.id}'),
          icon: TfIcons.delete,
          semanticLabel: l10n.autoDeleteRule(rule.name),
          onPressed: () => _delete(context, ref),
        ),
      ],
    );

    final body = wide
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: head),
                  Expanded(flex: 1, child: Text('${stats.runCount}')),
                  Expanded(flex: 3, child: Text(last)),
                  Expanded(
                    flex: 2,
                    child: Text(
                      health,
                      key: ValueKey('rule-health-${rule.id}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: TfSpacing.s2),
              Align(alignment: AlignmentDirectional.centerEnd, child: actions),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              head,
              const SizedBox(height: TfSpacing.s3),
              Text(
                l10n.autoRunsLine(stats.runCount, last),
                style: theme.textTheme.bodySmall,
              ),
              Text(
                l10n.autoHealthLine(health),
                key: ValueKey('rule-health-${rule.id}'),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: TfSpacing.s2),
              actions,
            ],
          );

    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(TfSpacing.s4),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(
            color: stats.failingRepeatedly ? c.dangerText : c.borderDivider,
          ),
          borderRadius: BorderRadius.circular(TfRadius.md),
        ),
        child: body,
      ),
    );
  }
}
