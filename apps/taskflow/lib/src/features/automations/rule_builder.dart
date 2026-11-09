/// The rule builder (S-80): a trigger, optional conditions and one or more
/// actions, with the plain-language summary, a live count of how many existing
/// tasks the rule would act on, loop warnings and a test against current data.
///
/// **Desktop** is two columns from 900 px: the three numbered sections on the
/// left, the summary, the test and the recent runs on the right, always in
/// view. **Touch platforms** (and any narrow window) get a stepped flow:
/// trigger, conditions, actions, then review, with Back and Next, the draft
/// kept across steps.
///
/// **Saving.** Errors (no action, an empty tag, a bad time) block Save with the
/// reason beside the field and in the review. A rule whose action can start
/// itself again (or a cycle with another rule) is a warning the domain does
/// not make an error; the builder treats it as a blocking reason until the
/// person ticks that they understand (S-80). The repository validates again
/// and a `RuleRejected` is shown, never swallowed.
///
/// **Not built from the plan:** the sample-event editor (the test picks a real
/// matching task or a made-up one), moving a rule between two columns by
/// drag, and a modal on desktop (the builder is a route on both platforms,
/// which keeps its deep link and the back button).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/live/live_query.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/forms/unsaved_guard.dart';
import '../../di/automation_providers.dart';
import '../../di/providers.dart';
import '../../di/rpg_providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../tasks/form/form_providers.dart' show formProjectsProvider;
import 'automation_data.dart';
import 'automation_labels.dart';
import 'rule_editors.dart';
import 'rule_templates.dart';
import 'rule_test.dart';

/// From this width the builder is two columns on a computer.
const double ruleBuilderWideBreakpoint = 900;

enum BuilderStep { trigger, conditions, actions, review }

class RuleBuilderScreen extends ConsumerWidget {
  const RuleBuilderScreen({super.key, this.ruleId, this.template});

  /// Null (or `new`) makes a rule.
  final String? ruleId;
  final String? template;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final data = builderData(ref);
    return ErrorBoundary<(RulesData, List<RuleTask>)>(
      value: data,
      reportAs: 'RuleBuilder',
      onRetry: () {
        ref.invalidate(rulesDataProvider);
        ref.invalidate(ruleTasksProvider);
      },
      onBack: () => const AutomationsRoute().go(context),
      loading: (_) => Padding(
        padding: const EdgeInsets.all(TfSpacing.s6),
        child: TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 6),
      ),
      data: (context, d) {
        final isNew = ruleId == null || ruleId == 'new';
        final line = isNew ? null : d.$1.find(ruleId!);
        if (!isNew && line == null) {
          return Padding(
            padding: const EdgeInsets.all(TfSpacing.s6),
            child: TfEmptyState.unavailable(
              title: l10n.autoBuilderGoneTitle,
              message: l10n.autoBuilderGoneBody,
              actionLabel: l10n.autoBuilderBack,
              onAction: () => const AutomationsRoute().go(context),
            ),
          );
        }
        return _Builder(
          key: ValueKey('builder-${ruleId ?? 'new'}'),
          line: line,
          rules: d.$1,
          tasks: d.$2,
          template: template,
        );
      },
    );
  }
}

class _Builder extends ConsumerStatefulWidget {
  const _Builder({
    super.key,
    required this.line,
    required this.rules,
    required this.tasks,
    this.template,
  });

  final RuleLine? line;
  final RulesData rules;
  final List<RuleTask> tasks;
  final String? template;

  @override
  ConsumerState<_Builder> createState() => _BuilderState();
}

class _BuilderState extends ConsumerState<_Builder> {
  late final TextEditingController _name;
  late bool _enabled;
  late AutomationTrigger _trigger;
  late List<AutomationCondition> _conditions;
  late List<AutomationAction> _actions;
  late String _initialJson;
  bool _ack = false;
  bool _saving = false;
  bool _tried = false;
  BuilderStep _step = BuilderStep.trigger;
  List<RuleIssue>? _rejected;

  AutomationRule? get _existing => widget.line?.rule;

  @override
  void initState() {
    super.initState();
    final r = _existing;
    if (r != null) {
      _name = TextEditingController(text: r.name);
      _enabled = r.enabled;
      _trigger = r.trigger;
      _conditions = [...r.conditions];
      _actions = [...r.actions];
    } else {
      _name = TextEditingController();
      _enabled = true;
      _trigger = defaultTrigger(TriggerKind.taskCompleted);
      _conditions = [];
      _actions = [];
      final template = ruleTemplateByKey(widget.template);
      if (template != null) {
        // The template's words come from the ARB, which needs a context.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final draft = template.build(context.l10n);
          setState(() {
            _name.text = draft.name;
            _trigger = draft.trigger;
            _conditions = [...draft.conditions];
            _actions = [...draft.actions];
            _initialJson = _currentJson();
          });
        });
      }
    }
    _initialJson = _currentJson();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _currentJson() => _rule().toJson().toString();

  bool get _dirty => _currentJson() != _initialJson;

  AutomationRule _rule() => AutomationRule(
        id: _existing?.id ?? 'draft',
        name: _name.text,
        enabled: _enabled,
        priority: _existing?.priority ?? widget.rules.lines.length,
        trigger: _trigger,
        conditions: _conditions,
        actions: _actions,
      );

  List<AutomationRule> get _others => [
        for (final r in widget.rules.rules)
          if (r.id != _existing?.id) r,
      ];

  void _edit(VoidCallback f) => setState(() {
        f();
        _ack = false;
        _rejected = null;
      });

  bool get _timeBased => _trigger.kind == TriggerKind.timeOfDay;

  String _projectName(String id) {
    final projects = ref.read(formProjectsProvider).asData?.value ?? const [];
    for (final p in projects) {
      if (p.id == id) return p.name;
    }
    return id;
  }

  String _ruleName(String id) {
    if (id == _existing?.id || id == 'draft') {
      return _name.text.trim().isEmpty ? context.l10n.autoUnnamed : _name.text;
    }
    return widget.rules.find(id)?.rule.name ?? context.l10n.autoUnnamed;
  }

  Future<bool> _save() async {
    final l10n = context.l10n;
    setState(() => _tried = true);
    final rule = _rule();
    final issues = RuleValidator.validate(rule, otherRules: _others);
    final loops = issues.where(
      (i) => i.code == IssueCode.loopSelf || i.code == IssueCode.loopCycle,
    );
    if (issues.any((i) => i.isError) || (loops.isNotEmpty && !_ack)) {
      setState(() => _step = BuilderStep.review);
      return false;
    }
    final repo = ref.read(automationRuleRepositoryProvider);
    final scope = TfOverlayScope.maybeOf(context);
    setState(() => _saving = true);
    var saved = false;
    final ok = await runWrite(
      context,
      ref,
      where: 'automation.save',
      message: l10n.autoSaveFailed,
      write: () async {
        try {
          if (_existing == null) {
            await repo.create(
              name: rule.name,
              trigger: rule.trigger,
              conditions: rule.conditions,
              actions: rule.actions,
              enabled: rule.enabled,
            );
          } else {
            await repo.update(
              _existing!.id,
              name: rule.name,
              enabled: rule.enabled,
              trigger: rule.trigger,
              conditions: rule.conditions,
              actions: rule.actions,
            );
          }
          saved = true;
        } on RuleRejected catch (e) {
          if (mounted) setState(() => _rejected = e.issues);
        }
      },
    );
    if (!mounted) return false;
    setState(() => _saving = false);
    if (!ok || !saved) return false;
    scope?.showToast(
      TfToastData(
        message: l10n.autoSaved(rule.name.trim()),
        dismissLabel: l10n.commonDismiss,
      ),
    );
    // The guard must not ask again on the way out.
    setState(() => _leave = true);
    if (mounted) const AutomationsRoute().go(context);
    return true;
  }

  bool _leave = false;

  Future<void> _test() async {
    final l10n = context.l10n;
    final now = ref.read(clockProvider)();
    final today = LocalDate(now.year, now.month, now.day);
    final result = testRule(
      rule: _rule(),
      others: _others,
      tasks: widget.tasks,
      today: today,
      now: now,
      sampleTitle: l10n.autoSampleTask,
    );
    await showRuleTestDialog(context, result: result, ruleName: _ruleName);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final touch = tfIsTouchPlatform(context);
    final stepped = touch || width < ruleBuilderWideBreakpoint;
    final twoColumns = !touch && width >= ruleBuilderWideBreakpoint;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final rule = _rule();
    final issues = RuleValidator.validate(rule, otherRules: _others);
    final errors = issues.where((i) => i.isError).toList();
    final loops = LoopAnalysis.forRule(rule, _others);
    final preview =
        RulePreview.count(rule, widget.tasks, today: ref.watch(todayProvider));
    final canSave = !_saving && errors.isEmpty && (loops.isEmpty || _ack);

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            _existing == null
                ? l10n.autoBuilderTitleNew
                : l10n.autoBuilderTitleEdit,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(
          l10n.autoBuilderSubtitle,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: TfColorSet.of(context).textSecondary,
              ),
        ),
      ],
    );

    final nameRow = _NameRow(
      controller: _name,
      enabled: _enabled,
      onEnabled: (v) => _edit(() => _enabled = v),
      error: (_tried || _name.text.isNotEmpty) &&
              errors.any((e) =>
                  e.code == IssueCode.nameEmpty ||
                  e.code == IssueCode.nameTooLong)
          ? issueText(
              l10n,
              errors
                  .firstWhere((e) =>
                      e.code == IssueCode.nameEmpty ||
                      e.code == IssueCode.nameTooLong)
                  .code,
            )
          : null,
      stats: widget.line?.stats,
    );

    final sections = <BuilderStep, Widget>{
      BuilderStep.trigger: _Section(
        number: 1,
        title: l10n.autoSecTrigger,
        subtitle: l10n.autoSecTriggerHint,
        child: TriggerEditor(
          trigger: _trigger,
          onChanged: (t) => _edit(() {
            _trigger = t;
            if (t.kind == TriggerKind.timeOfDay) _conditions = [];
            if (t.kind == TriggerKind.timeOfDay) {
              // Task actions cannot run without a task: drop them.
              _actions = [
                for (final a in _actions)
                  if (!a.kind.targetsTask) a,
              ];
            }
          }),
        ),
      ),
      BuilderStep.conditions: _Section(
        number: 2,
        title: l10n.autoSecConditions,
        subtitle: l10n.autoSecConditionsHint,
        child: ConditionsEditor(
          conditions: _conditions,
          enabled: !_timeBased,
          onChanged: (c) => _edit(() => _conditions = c),
        ),
      ),
      BuilderStep.actions: _Section(
        number: 3,
        title: l10n.autoSecActions,
        subtitle: l10n.autoSecActionsHint,
        child: ActionsEditor(
          actions: _actions,
          timeBased: _timeBased,
          onChanged: (a) => _edit(() => _actions = a),
        ),
      ),
    };

    final summary = _SummaryCard(
      text: ruleSummary(l10n, rule, projectName: _projectName),
    );
    final test = _TestCard(
      preview: preview,
      timeBased: _timeBased,
      onTest: _test,
      issues: issues,
      loops: loops,
      ruleName: _ruleName,
      ack: _ack,
      onAck: (v) => setState(() => _ack = v),
      showErrors: _tried,
      rejected: _rejected,
    );
    final recent = widget.line == null
        ? const SizedBox.shrink()
        : _RecentRuns(ruleId: widget.line!.rule.id);

    final Widget body;
    if (twoColumns) {
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final s in sections.values) ...[
                  s,
                  const SizedBox(height: TfSpacing.s4),
                ],
              ],
            ),
          ),
          const SizedBox(width: TfSpacing.s5),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                summary,
                const SizedBox(height: TfSpacing.s4),
                test,
                const SizedBox(height: TfSpacing.s4),
                recent,
              ],
            ),
          ),
        ],
      );
    } else {
      body = _SteppedFlow(
        step: _step,
        onStep: (s) => setState(() => _step = s),
        sections: sections,
        review: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            nameRow,
            const SizedBox(height: TfSpacing.s4),
            summary,
            const SizedBox(height: TfSpacing.s4),
            test,
            const SizedBox(height: TfSpacing.s4),
            recent,
          ],
        ),
      );
    }

    final bar = _BottomBar(
      canSave: canSave,
      saving: _saving,
      reason: errors.isNotEmpty
          ? issueText(l10n, errors.first.code)
          : (loops.isNotEmpty && !_ack ? l10n.autoNeedAck : null),
      onCancel: () => const AutomationsRoute().go(context),
      onSave: _save,
      stepped: stepped,
      step: _step,
      onStep: (s) => setState(() => _step = s),
    );

    return UnsavedGuard(
      dirty: _dirty && !_leave && !_saving,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              key: const ValueKey('builder-scroll'),
              padding: EdgeInsets.all(gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  const SizedBox(height: TfSpacing.s5),
                  if (twoColumns) ...[
                    nameRow,
                    const SizedBox(height: TfSpacing.s5),
                  ],
                  body,
                ],
              ),
            ),
          ),
          bar,
        ],
      ),
    );
  }
}

// ── pieces ──────────────────────────────────────────────────────────────────

class _NameRow extends StatelessWidget {
  const _NameRow({
    required this.controller,
    required this.enabled,
    required this.onEnabled,
    required this.error,
    required this.stats,
  });

  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<bool> onEnabled;
  final String? error;
  final RuleRunStats? stats;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Container(
      padding: const EdgeInsets.all(TfSpacing.s5),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfFormField(
            label: l10n.autoName,
            errorText: error,
            reserveErrorSpace: false,
            child: TfTextField(
              key: const ValueKey('rule-name'),
              controller: controller,
              semanticLabel: l10n.autoName,
              hintText: l10n.autoNameHint,
              hasError: error != null,
              reserveErrorSpace: false,
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          Wrap(
            spacing: TfSpacing.s6,
            runSpacing: TfSpacing.s3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TfToggle(
                key: const ValueKey('rule-enabled'),
                value: enabled,
                label: l10n.autoEnabled,
                onChanged: onEnabled,
              ),
              if (stats != null)
                Text(
                  l10n.autoHealthLine(
                    healthText(l10n, stats!.health),
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final int number;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Container(
      key: ValueKey('section-$number'),
      padding: const EdgeInsets.all(TfSpacing.s5),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.copperSubtle,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$number',
                  style:
                      theme.textTheme.labelLarge?.copyWith(color: c.copperText),
                ),
              ),
              const SizedBox(width: TfSpacing.s4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(title, style: theme.textTheme.titleMedium),
                    ),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s5),
          child,
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Container(
      key: const ValueKey('rule-summary'),
      padding: const EdgeInsets.all(TfSpacing.s5),
      decoration: BoxDecoration(
        color: c.copperSubtle,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child:
                Text(l10n.autoSummaryTitle, style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: TfSpacing.s3),
          Semantics(
            liveRegion: true,
            child: Text(
              text,
              key: const ValueKey('rule-summary-text'),
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class _TestCard extends StatelessWidget {
  const _TestCard({
    required this.preview,
    required this.timeBased,
    required this.onTest,
    required this.issues,
    required this.loops,
    required this.ruleName,
    required this.ack,
    required this.onAck,
    required this.showErrors,
    required this.rejected,
  });

  final PreviewResult preview;
  final bool timeBased;
  final VoidCallback onTest;
  final List<RuleIssue> issues;
  final List<LoopWarning> loops;
  final String Function(String id) ruleName;
  final bool ack;
  final ValueChanged<bool> onAck;
  final bool showErrors;
  final List<RuleIssue>? rejected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final warnings = [
      for (final i in issues)
        if (!i.isError &&
            i.code != IssueCode.loopSelf &&
            i.code != IssueCode.loopCycle)
          i,
    ];
    final errors = [
      for (final i in issues)
        if (i.isError) i
    ];
    return Container(
      padding: const EdgeInsets.all(TfSpacing.s5),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.autoTestCardTitle,
                style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.autoTestCardBody,
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: TfSpacing.s4),
          Text(
            timeBased
                ? l10n.autoPreviewTime
                : l10n.autoPreviewCount(preview.matching, preview.considered),
            key: const ValueKey('rule-preview'),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: TfSpacing.s4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IntrinsicWidth(
              child: TfButton.secondary(
                key: const ValueKey('rule-test'),
                label: l10n.autoTestButton,
                disabledReason:
                    errors.isNotEmpty ? l10n.autoTestNeedsValid : null,
                onPressed: errors.isNotEmpty ? null : onTest,
              ),
            ),
          ),
          for (final l in loops) ...[
            const SizedBox(height: TfSpacing.s4),
            TfBanner(
              key: const ValueKey('rule-loop'),
              kind: TfBannerKind.warning,
              title: l10n.autoLoopTitle,
              message: loopText(l10n, l, ruleName),
            ),
          ],
          if (loops.isNotEmpty) ...[
            const SizedBox(height: TfSpacing.s3),
            TfCheckbox(
              key: const ValueKey('rule-loop-ack'),
              value: ack,
              label: l10n.autoLoopAck,
              onChanged: (v) => onAck(v ?? false),
            ),
          ],
          if (errors.isNotEmpty && showErrors) ...[
            const SizedBox(height: TfSpacing.s4),
            for (final e in errors)
              Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s2),
                child: TfValidationMessage(
                  kind: TfValidationKind.error,
                  message: issueText(l10n, e.code),
                ),
              ),
          ],
          for (final w in warnings) ...[
            const SizedBox(height: TfSpacing.s2),
            TfValidationMessage(
              kind: TfValidationKind.warning,
              message: issueText(l10n, w.code),
            ),
          ],
          if (rejected != null) ...[
            const SizedBox(height: TfSpacing.s4),
            for (final e in rejected!)
              Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s2),
                child: TfValidationMessage(
                  key: const ValueKey('rule-rejected'),
                  kind: TfValidationKind.error,
                  message: issueText(l10n, e.code),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _RecentRuns extends ConsumerWidget {
  const _RecentRuns({required this.ruleId});

  final String ruleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final logs = ref.watch(recentRunsProvider(ruleId));
    return Container(
      padding: const EdgeInsets.all(TfSpacing.s5),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child:
                Text(l10n.autoRecentRuns, style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: TfSpacing.s3),
          ErrorBoundary<List<AutomationLogEntry>>(
            value: logs,
            level: ErrorBoundaryLevel.component,
            reportAs: 'RuleRecentRuns',
            onRetry: () => ref.invalidate(recentRunsProvider(ruleId)),
            loading: (_) => TfSkeletonList(
              semanticLabel: l10n.commonLoading,
              rows: 2,
            ),
            data: (context, entries) {
              if (entries.isEmpty) {
                return Text(
                  l10n.autoRecentNone,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.textSecondary,
                  ),
                );
              }
              return Column(
                key: const ValueKey('rule-recent'),
                children: [
                  for (final e in entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            e.status == RunStatus.success
                                ? TfIcons.check
                                : TfIcons.close,
                            size: 16,
                            color: e.status == RunStatus.success
                                ? c.successText
                                : c.dangerText,
                          ),
                          const SizedBox(width: TfSpacing.s3),
                          Expanded(
                            child: Text(
                              '${e.status == RunStatus.success ? l10n.autoStatusSuccess : l10n.autoStatusFailed}: ${logMessageText(l10n, e)}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SteppedFlow extends StatelessWidget {
  const _SteppedFlow({
    required this.step,
    required this.onStep,
    required this.sections,
    required this.review,
  });

  final BuilderStep step;
  final ValueChanged<BuilderStep> onStep;
  final Map<BuilderStep, Widget> sections;
  final Widget review;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final index = BuilderStep.values.indexOf(step);
    final name = switch (step) {
      BuilderStep.trigger => l10n.autoSecTrigger,
      BuilderStep.conditions => l10n.autoSecConditions,
      BuilderStep.actions => l10n.autoSecActions,
      BuilderStep.review => l10n.autoSecReview,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            l10n.autoStepLabel(index + 1, BuilderStep.values.length, name),
            key: const ValueKey('builder-step'),
            style: theme.textTheme.titleSmall?.copyWith(color: c.textSecondary),
          ),
        ),
        const SizedBox(height: TfSpacing.s4),
        if (step == BuilderStep.review) review else sections[step]!,
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.canSave,
    required this.saving,
    required this.reason,
    required this.onCancel,
    required this.onSave,
    required this.stepped,
    required this.step,
    required this.onStep,
  });

  final bool canSave;
  final bool saving;
  final String? reason;
  final VoidCallback onCancel;
  final Future<bool> Function() onSave;
  final bool stepped;
  final BuilderStep step;
  final ValueChanged<BuilderStep> onStep;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final index = BuilderStep.values.indexOf(step);
    final last = index == BuilderStep.values.length - 1;
    final showSave = !stepped || last;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: TfSpacing.s5,
        vertical: TfSpacing.s4,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.borderDivider)),
      ),
      child: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: TfSpacing.s4,
        runSpacing: TfSpacing.s3,
        children: [
          TfButton.tertiary(
            key: const ValueKey('builder-cancel'),
            label: l10n.autoCancel,
            onPressed: onCancel,
          ),
          if (stepped && index > 0)
            TfButton.secondary(
              key: const ValueKey('builder-back'),
              label: l10n.autoStepBack,
              onPressed: () => onStep(BuilderStep.values[index - 1]),
            ),
          if (stepped && !last)
            TfButton.primary(
              key: const ValueKey('builder-next'),
              label: l10n.autoStepNext,
              onPressed: () => onStep(BuilderStep.values[index + 1]),
            ),
          if (showSave)
            TfButton.primary(
              key: const ValueKey('builder-save'),
              label: saving ? l10n.autoSaving : l10n.autoSave,
              disabledReason: canSave ? null : reason,
              onPressed: canSave ? () => onSave() : null,
            ),
        ],
      ),
    );
  }
}

/// The last five runs of a rule (S-80 "Recent runs").
final recentRunsProvider = StreamProvider.autoDispose
    .family<List<AutomationLogEntry>, String>((ref, ruleId) {
  final logs = ref.watch(automationLogRepositoryProvider);
  return liveQuery(
    ref.watch(automationChangesProvider),
    () => logs.entries(ruleId: ruleId, limit: 5),
  );
});
