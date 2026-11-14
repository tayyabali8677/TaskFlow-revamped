/// The Focus hub (S-46): the timer, the task it is for, today's progress and
/// sessions, and the way to the settings and the history.
///
/// The timer lives in `FocusController`, not here, so leaving this screen
/// changes nothing: the session keeps running and the floating widget on the
/// shell keeps it in reach. This screen only shows it and sends it commands.
///
/// Desktop at 960 px and up puts the timer and its task beside today's
/// figures; narrower (and Android) stacks them. Android gets the same screen
/// full height; the "keep the screen on" option needs a platform plugin and is
/// not built.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart' show FocusSettingsStore;
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../calendar/calendar_labels.dart' show durationText;
import 'blocker/focus_lock.dart';
import 'focus_actions.dart';
import 'focus_controller.dart';
import 'focus_loading.dart';
import 'focus_settings_sheet.dart';
import 'focus_stats_providers.dart';
import 'task_picker.dart';
import 'timer_panel.dart';
import 'today_panel.dart';

/// Window width from which the timer and today's figures sit side by side.
const double focusWideBreakpoint = 960;

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key, this.link = const FocusRoute()});

  /// The location that opened the screen; its `task` preselects the picker.
  final FocusRoute link;

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  /// The picker's choice for the next session.
  String? _taskId;
  String? _taskTitle;

  /// A task the link asked for; offered as a switch when a session is
  /// already running on something else.
  String? _linkId;
  String? _linkTitle;

  @override
  void initState() {
    super.initState();
    _applyLink();
  }

  @override
  void didUpdateWidget(FocusScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.link.taskId != widget.link.taskId) _applyLink();
  }

  Future<void> _applyLink() async {
    final id = widget.link.taskId;
    if (id == null) return;
    final row = await ref.read(taskRepositoryProvider).find(id);
    if (!mounted || row == null || widget.link.taskId != id) return;
    final active =
        ref.read(focusControllerProvider).value?.timer.isActive ?? false;
    setState(() {
      _linkId = row.id;
      _linkTitle = row.title;
      if (!active) {
        _taskId = row.id;
        _taskTitle = row.title;
      }
    });
  }

  Future<void> _openSettings(FocusState state) async {
    final goal = ref.read(focusGoalProvider).value ??
        FocusSettingsStore.defaultGoalMinutes;
    await showFocusSettings(
      context,
      ref,
      settings: state.timer.settings,
      goalMinutes: goal,
    );
  }

  Future<void> _switchToLink() async {
    final id = _linkId;
    if (id == null) return;
    final started = await FocusActions(context, ref)
        .start(taskId: id, taskTitle: _linkTitle);
    if (started && mounted) {
      setState(() {
        _linkId = null;
        _linkTitle = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final focus = ref.watch(focusControllerProvider);

    return FocusLockScope(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: ListView(
            key: const ValueKey('focus-hub'),
            padding: EdgeInsets.all(gutter),
            children: [
              // Title at the start; the sibling pages as quiet links at the end.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: TfSpacing.s4,
                runSpacing: TfSpacing.s3,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.focusTitle,
                      style: theme.textTheme.headlineLarge,
                    ),
                  ),
                  Wrap(
                    spacing: TfSpacing.s2,
                    runSpacing: TfSpacing.s2,
                    children: [
                      TfButton.tertiary(
                        key: const ValueKey('focus-open-history'),
                        label: l10n.focusHistory,
                        onPressed: () => const FocusHistoryRoute().go(context),
                      ),
                      TfButton.tertiary(
                        key: const ValueKey('focus-open-sound'),
                        label: l10n.fsoundLink,
                        onPressed: () => const FocusSoundRoute().go(context),
                      ),
                      TfButton.tertiary(
                        key: const ValueKey('focus-open-blocker'),
                        label: l10n.blockerLink,
                        onPressed: () => const FocusBlockerRoute().go(context),
                      ),
                      TfButton.tertiary(
                        key: const ValueKey('focus-open-settings'),
                        label: l10n.focusSettings,
                        onPressed: focus.value == null
                            ? null
                            : () => _openSettings(focus.value!),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: TfSpacing.s5),
              focus.when(
                skipLoadingOnReload: true,
                loading: () => const FocusLoading(),
                error: (_, __) => TfErrorState.component(
                  title: l10n.focusLoadErrorTitle,
                  message: l10n.focusLoadError,
                  retryLabel: l10n.focusRetry,
                  onRetry: () => ref.invalidate(focusControllerProvider),
                ),
                data: (state) => _Body(
                  state: state,
                  wide: width >= focusWideBreakpoint,
                  taskId: _taskId,
                  taskTitle: _taskTitle,
                  onTaskChanged: (id, title) => setState(() {
                    _taskId = id;
                    _taskTitle = title;
                  }),
                  switchTitle: _linkId != null && _linkId != state.timer.taskId
                      ? _linkTitle
                      : null,
                  onSwitch: _switchToLink,
                  onDismissSwitch: () => setState(() {
                    _linkId = null;
                    _linkTitle = null;
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.state,
    required this.wide,
    required this.taskId,
    required this.taskTitle,
    required this.onTaskChanged,
    required this.switchTitle,
    required this.onSwitch,
    required this.onDismissSwitch,
  });

  final FocusState state;
  final bool wide;
  final String? taskId;
  final String? taskTitle;
  final void Function(String? id, String? title) onTaskChanged;
  final String? switchTitle;
  final VoidCallback onSwitch;
  final VoidCallback onDismissSwitch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final timer = state.timer;
    final controller = ref.read(focusControllerProvider.notifier);
    final prompt = state.replayPrompt;
    final recovery = state.recovery;

    final notices = <Widget>[
      if (prompt != null)
        Padding(
          padding: const EdgeInsets.only(bottom: TfSpacing.s5),
          child: Column(
            key: const ValueKey('focus-review'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TfBanner(
                kind: TfBannerKind.warning,
                title: l10n.focusReviewTitle,
                message: l10n.focusReviewBody(
                  prompt.workSessions,
                  durationText(l10n, prompt.awayMs ~/ 60000),
                ),
              ),
              const SizedBox(height: TfSpacing.s3),
              Wrap(
                spacing: TfSpacing.s3,
                runSpacing: TfSpacing.s2,
                children: [
                  TfButton.primary(
                    key: const ValueKey('focus-review-credit'),
                    label: l10n.focusReviewCredit(prompt.workSessions),
                    onPressed: () => runGuarded(
                      context,
                      ref,
                      'focus.review.credit',
                      () => controller.resolveReplay(credit: true),
                    ),
                  ),
                  TfButton.secondary(
                    key: const ValueKey('focus-review-discard'),
                    label: l10n.focusReviewDiscard,
                    onPressed: () => runGuarded(
                      context,
                      ref,
                      'focus.review.discard',
                      () => controller.resolveReplay(credit: false),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      if (recovery != null && prompt == null)
        Padding(
          padding: const EdgeInsets.only(bottom: TfSpacing.s5),
          child: TfBanner(
            key: const ValueKey('focus-recovered'),
            kind: TfBannerKind.info,
            title: l10n.focusRecoveredTitle,
            message: l10n.focusRecoveredBody(recovery.phasesCompleted),
            onDismiss: controller.dismissRecovery,
            dismissLabel: l10n.commonDismiss,
          ),
        ),
      if (switchTitle != null && prompt == null)
        Padding(
          padding: const EdgeInsets.only(bottom: TfSpacing.s5),
          child: TfBanner(
            key: const ValueKey('focus-switch'),
            kind: TfBannerKind.info,
            message: l10n.focusSwitchBanner(switchTitle!),
            actionLabel: l10n.focusSwitchAction,
            onAction: onSwitch,
            onDismiss: onDismissSwitch,
            dismissLabel: l10n.commonDismiss,
          ),
        ),
    ];

    final timerColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (prompt == null)
          FocusTimerPanel(timer: timer, taskId: taskId, taskTitle: taskTitle),
        if (timer.isIdle && prompt == null) ...[
          const SizedBox(height: TfSpacing.s5),
          FocusTaskPicker(
            taskId: taskId,
            taskTitle: taskTitle,
            onChanged: onTaskChanged,
          ),
        ],
      ],
    );

    const todayColumn = FocusTodayPanel();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...notices,
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: timerColumn),
              const SizedBox(width: TfSpacing.s7),
              const Expanded(flex: 4, child: todayColumn),
            ],
          )
        else ...[
          timerColumn,
          const SizedBox(height: TfSpacing.s6),
          todayColumn,
        ],
      ],
    );
  }
}

/// Runs a controller command from a button; a failure becomes the standard
/// toast instead of an unhandled error.
Future<void> runGuarded(
  BuildContext context,
  WidgetRef ref,
  String where,
  Future<Object?> Function() op,
) =>
    FocusActions(context, ref).run(where, op);
