/// Distraction blocker (S-50): what this build can block, the permissions it
/// needs, the blocklist, strict mode, the override and the focus lock.
///
/// **Honest.** Every claim comes from `BlockerCapabilities`. On a build that
/// cannot enforce (this one) the screen says so first, in plain words, keeps
/// the list editable (it is kept for later) and offers the focus lock, which
/// works everywhere. There is no switch that appears to block and does not:
/// the master switch is disabled with its reason.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/providers.dart' show clockProvider;
import '../../../l10n/l10n.dart';
import '../../../shell/page_column.dart';
import '../../tasks/form/form_labels.dart' show timePickerLabels, uses24Hour;
import 'app_picker.dart';
import 'blocker_controller.dart';
import 'blocker_labels.dart';

class BlockerScreen extends ConsumerStatefulWidget {
  const BlockerScreen({super.key});

  @override
  ConsumerState<BlockerScreen> createState() => _BlockerScreenState();
}

class _BlockerScreenState extends ConsumerState<BlockerScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Permissions are granted in a system page the person leaves the app to
    // open; ask again when they come back.
    _lifecycle = AppLifecycleListener(
      onResume: () =>
          ref.read(blockerControllerProvider.notifier).refreshCapabilities(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = ref.watch(blockerControllerProvider);
    final c = ref.read(blockerControllerProvider.notifier);
    final gutter =
        MediaQuery.sizeOf(context).width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    const gap = SizedBox(height: TfSpacing.s5);
    return PageColumn(
      child: SingleChildScrollView(
        key: const ValueKey('blocker-scroll'),
        padding: EdgeInsets.all(gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.blockerTitle,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.blockerSubtitle,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: TfColorSet.of(context).textSecondary,
                  ),
            ),
            gap,
            if (s.problem != null) ...[
              _ProblemNotice(problem: s.problem!, onDismiss: c.dismissProblem),
              gap,
            ],
            _Capabilities(state: s),
            gap,
            // What app blocking really does on Android (P15-T11); hidden
            // where nothing can be blocked.
            if (s.caps.appBlocking) ...[
              const _Limits(),
              gap,
            ],
            if (s.permissionsMissing) ...[
              _Permissions(state: s, controller: c),
              gap,
            ],
            _Status(state: s, controller: c),
            gap,
            // Blocking on chosen days and hours (P16-K6); only where apps
            // can be blocked.
            if (s.caps.appBlocking) ...[
              _Schedule(state: s, controller: c),
              gap,
            ],
            _FocusLock(state: s, controller: c),
            gap,
            _ListPanel(state: s, controller: c),
            gap,
            _Override(state: s, controller: c),
          ],
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child, this.panelKey});

  final String title;
  final Widget child;
  final Key? panelKey;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return DecoratedBox(
      key: panelKey,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            const SizedBox(height: TfSpacing.s4),
            child,
          ],
        ),
      ),
    );
  }
}

class _ProblemNotice extends StatelessWidget {
  const _ProblemNotice({required this.problem, required this.onDismiss});

  final BlockerProblem problem;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      liveRegion: true,
      child: TfBanner(
        key: const ValueKey('blocker-problem'),
        kind: TfBannerKind.error,
        message: problem == BlockerProblem.saveFailed
            ? l10n.blockerSaveFailed
            : l10n.blockerStartFailed,
        dismissLabel: l10n.blockerDismiss,
        onDismiss: onDismiss,
      ),
    );
  }
}

class _Capabilities extends StatelessWidget {
  const _Capabilities({required this.state});

  final BlockerState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final caps = state.caps;
    return _Panel(
      title: l10n.blockerCapTitle,
      panelKey: const ValueKey('blocker-caps'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            capabilitiesLine(l10n, caps),
            key: const ValueKey('blocker-caps-line'),
            // A sentence, not a heading: the card's own title is the heading.
            style: text.bodyLarge,
          ),
          if (!caps.canEnforce) ...[
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.blockerCapNoneBody,
              key: const ValueKey('blocker-caps-none'),
              style: text.bodyMedium?.copyWith(
                color: TfColorSet.of(context).textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Limits extends StatelessWidget {
  const _Limits();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final secondary = TfColorSet.of(context).textSecondary;
    Widget line(String key, String t) => Padding(
          padding: const EdgeInsets.only(top: TfSpacing.s2),
          child: Text(t,
              key: ValueKey(key),
              style: text.bodyMedium?.copyWith(color: secondary)),
        );
    return _Panel(
      title: l10n.appblockLimitsTitle,
      panelKey: const ValueKey('appblock-limits'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.appblockLimitsDoes, style: text.bodyMedium),
          line('appblock-limit-delay', l10n.appblockLimitsDelay),
          line('appblock-limit-process', l10n.appblockLimitsProcess),
          line('appblock-limit-sites', l10n.appblockLimitsSites),
          line('appblock-limit-escape', l10n.appblockLimitsEscape),
        ],
      ),
    );
  }
}

class _Permissions extends ConsumerStatefulWidget {
  const _Permissions({required this.state, required this.controller});

  final BlockerState state;
  final BlockerController controller;

  @override
  ConsumerState<_Permissions> createState() => _PermissionsState();
}

class _PermissionsState extends ConsumerState<_Permissions> {
  BlockerPermission? _failed;

  Future<void> _open(BlockerPermission p) async {
    final ok = await widget.controller.openPermissionSettings(p);
    if (mounted) setState(() => _failed = ok ? null : p);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final secondary = TfColorSet.of(context).textSecondary;
    return _Panel(
      title: l10n.blockerPermTitle,
      panelKey: const ValueKey('blocker-permissions'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.blockerPermBody, style: text.bodyMedium),
          for (final p in widget.state.caps.needsPermission) ...[
            const SizedBox(height: TfSpacing.s4),
            Text(permissionName(l10n, p), style: text.labelLarge),
            Text(
              permissionWhy(l10n, p),
              style: text.bodyMedium?.copyWith(color: secondary),
            ),
            const SizedBox(height: TfSpacing.s2),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: IntrinsicWidth(
                child: TfButton.secondary(
                  key: ValueKey('blocker-open-${p.key}'),
                  label: l10n.blockerPermOpen(permissionName(l10n, p)),
                  onPressed: () => _open(p),
                ),
              ),
            ),
            if (_failed == p)
              Padding(
                padding: const EdgeInsets.only(top: TfSpacing.s2),
                child: Text(
                  l10n.blockerPermOpenFailed(permissionName(l10n, p)),
                  key: const ValueKey('blocker-open-failed'),
                  style: text.bodyMedium,
                ),
              ),
          ],
          const SizedBox(height: TfSpacing.s4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IntrinsicWidth(
              child: TfButton.tertiary(
                key: const ValueKey('blocker-recheck'),
                label: l10n.blockerPermRecheck,
                onPressed: widget.controller.refreshCapabilities,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Status extends ConsumerWidget {
  const _Status({required this.state, required this.controller});

  final BlockerState state;
  final BlockerController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final secondary = TfColorSet.of(context).textSecondary;
    final s = state;
    final now = ref.watch(clockProvider)();
    final material = MaterialLocalizations.of(context);
    String time(DateTime t) =>
        material.formatTimeOfDay(TimeOfDay.fromDateTime(t));
    final switchReason = !s.caps.canEnforce
        ? l10n.blockerSwitchUnavailable
        : (!s.canEditList ? l10n.blockerStrictLocked : null);
    final strictReason = !s.caps.strictMode
        ? l10n.blockerStrictUnavailable
        : (s.strict && s.periodActive ? l10n.blockerStrictOffLocked : null);
    return _Panel(
      title: l10n.blockerStatusTitle,
      panelKey: const ValueKey('blocker-status'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              statusLine(l10n, s, now: now, time: time),
              key: const ValueKey('blocker-status-line'),
              style: text.headlineSmall,
            ),
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            s.sessionActive
                ? l10n.blockerSessionRunning
                : l10n.blockerSessionNone,
            key: const ValueKey('blocker-session-line'),
            style: text.bodyMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: TfSpacing.s4),
          TfToggle(
            key: const ValueKey('blocker-enabled'),
            value: s.enabled,
            label: l10n.blockerSwitchLabel,
            disabledReason: switchReason,
            onChanged: switchReason == null ? controller.setEnabled : null,
          ),
          const SizedBox(height: TfSpacing.s3),
          TfToggle(
            key: const ValueKey('blocker-strict'),
            value: s.strict,
            label: l10n.blockerStrictLabel,
            disabledReason: strictReason,
            onChanged: strictReason == null ? controller.setStrict : null,
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.blockerStrictHelp,
            style: text.bodyMedium?.copyWith(color: secondary),
          ),
        ],
      ),
    );
  }
}

/// Block on a schedule (P16-K6): the switch, the days, the two times, what
/// the schedule is doing now, and the honest limit.
class _Schedule extends ConsumerWidget {
  const _Schedule({required this.state, required this.controller});

  final BlockerState state;
  final BlockerController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final secondary = TfColorSet.of(context).textSecondary;
    final material = MaterialLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final s = state;
    final plan = s.schedule;
    final locked = !s.canEditList;
    final reason = locked ? l10n.appblockScheduleLocked : null;
    void set(BlockSchedule next) {
      if (!locked) controller.setSchedule(next);
    }

    // The days in the locale's week order (MaterialLocalizations: 0 is
    // Sunday), named by the locale's short weekday.
    final first = material.firstDayOfWeekIndex;
    final days = [
      for (var i = 0; i < 7; i++) ((first + i) % 7 == 0 ? 7 : (first + i) % 7),
    ];
    // 2026-11-16 is a Monday: day d is 2026-11-(15 + d).
    String dayName(int d) =>
        DateFormat.E(locale).format(DateTime(2026, 11, 15 + d));

    final now = ref.watch(clockProvider)();
    String clock(DateTime t) =>
        material.formatTimeOfDay(TimeOfDay.fromDateTime(t));
    String? line;
    if (plan.enabled && plan.isUsable) {
      final end = plan.endOfWindow(now);
      final next = plan.nextChange(now);
      if (end != null) {
        line = l10n.appblockScheduleNow(end);
      } else if (next != null) {
        final when = '${dayName(next.weekday)} ${clock(next)}';
        line = l10n.appblockScheduleNext(when);
      }
    }

    return _Panel(
      title: l10n.appblockScheduleTitle,
      panelKey: const ValueKey('blocker-schedule'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.appblockScheduleBody,
            style: text.bodyMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: TfSpacing.s3),
          TfToggle(
            key: const ValueKey('blocker-schedule-toggle'),
            value: plan.enabled,
            label: l10n.appblockScheduleToggle,
            disabledReason: reason,
            onChanged: locked ? null : (on) => set(plan.copyWith(enabled: on)),
          ),
          if (plan.enabled) ...[
            const SizedBox(height: TfSpacing.s3),
            Text(l10n.appblockScheduleDays, style: text.labelLarge),
            const SizedBox(height: TfSpacing.s2),
            Wrap(
              spacing: TfSpacing.s2,
              runSpacing: TfSpacing.s2,
              children: [
                for (final d in days)
                  TfChip.selectable(
                    key: ValueKey('blocker-schedule-day-$d'),
                    label: dayName(d),
                    selected: plan.weekdays.contains(d),
                    disabledReason: reason,
                    onSelectedChanged: (on) => set(plan.copyWith(
                      weekdays: on
                          ? {...plan.weekdays, d}
                          : ({...plan.weekdays}..remove(d)),
                    )),
                  ),
              ],
            ),
            const SizedBox(height: TfSpacing.s3),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: [
                for (final (key, label, value, isStart) in [
                  (
                    'blocker-schedule-start',
                    l10n.appblockScheduleFrom,
                    plan.startMinute,
                    true
                  ),
                  (
                    'blocker-schedule-end',
                    l10n.appblockScheduleUntil,
                    plan.endMinute,
                    false
                  ),
                ])
                  SizedBox(
                    width: 220,
                    child: TfFormField(
                      label: label,
                      child: TfTimeField(
                        key: ValueKey(key),
                        value: value,
                        semanticLabel: label,
                        labels: timePickerLabels(context),
                        is24Hour: uses24Hour(context),
                        disabledReason: reason,
                        reserveErrorSpace: false,
                        onChanged: locked
                            ? null
                            : (m) {
                                if (m == null) return;
                                set(isStart
                                    ? plan.copyWith(startMinute: m)
                                    : plan.copyWith(endMinute: m));
                              },
                      ),
                    ),
                  ),
              ],
            ),
            if (plan.weekdays.isEmpty)
              _Note(
                  keyName: 'blocker-schedule-no-days',
                  text: l10n.appblockScheduleNoDays),
            if (plan.startMinute == plan.endMinute)
              _Note(
                  keyName: 'blocker-schedule-same',
                  text: l10n.appblockScheduleSame)
            else if (plan.overnight)
              _Note(
                  keyName: 'blocker-schedule-overnight',
                  text: l10n.appblockScheduleOvernight),
            if (line != null)
              Padding(
                padding: const EdgeInsets.only(top: TfSpacing.s3),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    line,
                    key: const ValueKey('blocker-schedule-line'),
                    style: text.bodyLarge,
                  ),
                ),
              ),
          ],
          const SizedBox(height: TfSpacing.s3),
          Text(
            l10n.appblockScheduleLimit,
            key: const ValueKey('blocker-schedule-limit'),
            style: text.bodyMedium?.copyWith(color: secondary),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.keyName, required this.text});

  final String keyName;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: TfSpacing.s2),
        child: Text(
          text,
          key: ValueKey(keyName),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
}

class _FocusLock extends StatelessWidget {
  const _FocusLock({required this.state, required this.controller});

  final BlockerState state;
  final BlockerController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _Panel(
      title: l10n.blockerLockTitle,
      panelKey: const ValueKey('blocker-lock'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.blockerLockBody,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: TfColorSet.of(context).textSecondary,
                ),
          ),
          const SizedBox(height: TfSpacing.s3),
          TfToggle(
            key: const ValueKey('blocker-lock-toggle'),
            value: state.focusLock,
            label: l10n.blockerLockToggle,
            onChanged: controller.setFocusLock,
          ),
        ],
      ),
    );
  }
}

class _ListPanel extends StatefulWidget {
  const _ListPanel({required this.state, required this.controller});

  final BlockerState state;
  final BlockerController controller;

  @override
  State<_ListPanel> createState() => _ListPanelState();
}

class _ListPanelState extends State<_ListPanel> {
  final TextEditingController _input = TextEditingController();
  BlockTarget _kind = BlockTarget.app;
  BlockMode _mode = BlockMode.block;
  BlockAddProblem? _problem;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final problem = await widget.controller.add(
      _input.text,
      kind: _kind,
      mode: _mode,
    );
    if (!mounted) return;
    setState(() => _problem = problem);
    if (problem == null) _input.clear();
  }

  String _problemText(AppLocalizations l10n, BlockAddProblem p) => switch (p) {
        BlockAddProblem.empty => l10n.blockerAddEmpty,
        BlockAddProblem.invalid => l10n.blockerAddInvalid,
        BlockAddProblem.duplicate => l10n.blockerAddDuplicate,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final secondary = TfColorSet.of(context).textSecondary;
    final s = widget.state;
    final locked = !s.canEditList;
    final hint = _kind == BlockTarget.app
        ? l10n.blockerAddHintApp
        : l10n.blockerAddHintSite;
    return _Panel(
      title: l10n.blockerListTitle,
      panelKey: const ValueKey('blocker-list'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.blockerListIntro,
            style: text.bodyMedium?.copyWith(color: secondary),
          ),
          if (locked) ...[
            const SizedBox(height: TfSpacing.s3),
            TfBanner(
              key: const ValueKey('blocker-locked'),
              kind: TfBannerKind.info,
              message: l10n.blockerStrictLocked,
            ),
          ],
          if (s.caps.appBlocking) ...[
            const SizedBox(height: TfSpacing.s4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: IntrinsicWidth(
                child: TfButton.primary(
                  key: const ValueKey('appblock-choose'),
                  label: l10n.appblockChoose,
                  disabledReason: locked ? l10n.blockerStrictLocked : null,
                  onPressed:
                      locked ? null : () => showBlockerAppPicker(context),
                ),
              ),
            ),
          ],
          const SizedBox(height: TfSpacing.s4),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              TfSegmentedControl<BlockTarget>(
                key: const ValueKey('blocker-kind'),
                semanticLabel: l10n.blockerAddLabel,
                value: _kind,
                onChanged: locked ? null : (v) => setState(() => _kind = v),
                segments: [
                  TfSegment(
                    value: BlockTarget.app,
                    label: l10n.blockerKindApp,
                  ),
                  TfSegment(
                    value: BlockTarget.site,
                    label: l10n.blockerKindSite,
                  ),
                ],
              ),
              TfSegmentedControl<BlockMode>(
                key: const ValueKey('blocker-mode'),
                semanticLabel: l10n.blockerModeBlock,
                value: _mode,
                onChanged: locked ? null : (v) => setState(() => _mode = v),
                segments: [
                  TfSegment(
                    value: BlockMode.block,
                    label: l10n.blockerModeBlock,
                  ),
                  TfSegment(
                    value: BlockMode.allow,
                    label: l10n.blockerModeAllow,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s3),
          TfFormField(
            label: l10n.blockerAddLabel,
            errorText: _problem == null ? null : _problemText(l10n, _problem!),
            child: TfTextField(
              key: const ValueKey('blocker-input'),
              controller: _input,
              hintText: hint,
              semanticLabel: l10n.blockerAddLabel,
              enabled: !locked,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _add(),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IntrinsicWidth(
              child: TfButton.secondary(
                key: const ValueKey('blocker-add'),
                label: l10n.blockerAddButton,
                disabledReason: locked ? l10n.blockerStrictLocked : null,
                onPressed: locked ? null : _add,
              ),
            ),
          ),
          const SizedBox(height: TfSpacing.s5),
          if (s.list.isEmpty)
            Text(
              l10n.blockerListEmpty,
              key: const ValueKey('blocker-empty'),
              style: text.bodyMedium?.copyWith(color: secondary),
            )
          else ...[
            _Group(
              heading: l10n.blockerListAppsHeading,
              items: s.list.ofKind(BlockTarget.app).toList(),
              state: s,
              controller: widget.controller,
            ),
            _Group(
              heading: l10n.blockerListSitesHeading,
              items: s.list.ofKind(BlockTarget.site).toList(),
              state: s,
              controller: widget.controller,
            ),
          ],
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.heading,
    required this.items,
    required this.state,
    required this.controller,
  });

  final String heading;
  final List<BlockItem> items;
  final BlockerState state;
  final BlockerController controller;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final locked = !state.canEditList;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(heading, style: Theme.of(context).textTheme.labelLarge),
        ),
        const SizedBox(height: TfSpacing.s2),
        for (final item in items)
          Row(
            key: ValueKey('blocker-item-${item.id}'),
            children: [
              Expanded(
                child: TfToggle(
                  value: item.enabled,
                  label: item.mode == BlockMode.allow
                      ? l10n.blockerItemAllowed(item.pattern)
                      : item.pattern,
                  disabledReason: locked ? l10n.blockerStrictLocked : null,
                  onChanged: locked
                      ? null
                      : (on) => controller.toggleItem(item.id, on),
                ),
              ),
              TfIconButton(
                key: ValueKey('blocker-remove-${item.id}'),
                icon: TfIcons.delete,
                semanticLabel: l10n.blockerItemRemove(item.pattern),
                disabledReason: locked ? l10n.blockerStrictLocked : null,
                onPressed: locked ? null : () => controller.remove(item.id),
              ),
            ],
          ),
        const SizedBox(height: TfSpacing.s3),
      ],
    );
  }
}

class _Override extends ConsumerWidget {
  const _Override({required this.state, required this.controller});

  final BlockerState state;
  final BlockerController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final secondary = TfColorSet.of(context).textSecondary;
    final s = state;
    final material = MaterialLocalizations.of(context);
    final reason = s.canOverride
        ? null
        : (s.strict && s.periodActive
            ? l10n.blockerOverrideStrict
            : l10n.blockerOverrideNeedsBlocking);

    Widget button(OverrideChoice choice, String label) => IntrinsicWidth(
          child: TfButton.secondary(
            key: ValueKey('blocker-override-${choice.key}'),
            label: label,
            disabledReason: reason,
            onPressed:
                reason == null ? () => controller.grantOverride(choice) : null,
          ),
        );

    String when(DateTime t) =>
        '${material.formatShortDate(t)} ${material.formatTimeOfDay(TimeOfDay.fromDateTime(t))}';

    return _Panel(
      title: l10n.blockerOverrideTitle,
      panelKey: const ValueKey('blocker-override'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.blockerOverrideBody,
            style: text.bodyMedium?.copyWith(color: secondary),
          ),
          if (reason != null) ...[
            const SizedBox(height: TfSpacing.s2),
            Text(
              reason,
              key: const ValueKey('blocker-override-reason'),
              style: text.bodyMedium,
            ),
          ],
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              button(OverrideChoice.fiveMinutes, l10n.blockerOverride5),
              button(OverrideChoice.fifteenMinutes, l10n.blockerOverride15),
              button(OverrideChoice.unlockOnce, l10n.blockerOverrideOnce),
            ],
          ),
          const SizedBox(height: TfSpacing.s5),
          Semantics(
            header: true,
            child: Text(l10n.blockerLogTitle, style: text.labelLarge),
          ),
          const SizedBox(height: TfSpacing.s2),
          if (s.log.isEmpty)
            Text(
              l10n.blockerLogEmpty,
              key: const ValueKey('blocker-log-empty'),
              style: text.bodyMedium?.copyWith(color: secondary),
            )
          else
            for (final e in s.log.take(10))
              Text(
                l10n.blockerLogLine(when(e.at), choiceName(l10n, e.choice)),
                style: text.bodyMedium,
              ),
        ],
      ),
    );
  }
}
