/// First-run setup (S-92, P7-T41, P13-T02): four steps, skippable at any
/// time.
///
/// 1. What you will use it for (Work, Personal, Study), a starting point for
///    which modules to show.
/// 2. A look: one theme per character, applied the moment it is picked (the
///    whole screen changes, so the choice is seen, not described). The full
///    list stays in Settings, Appearance.
/// 3. Which modules to show. The app has nine optional ones; showing all of
///    them to a new person is the old app's biggest usability failure.
/// 4. Ready: optional sample data, then finish.
///
/// The bar under the step line counts real choices, not steps passed
/// (P13-T02): use, look and modules, plus the language when one was chosen
/// on this device. A choice counts when the person makes it here or when the
/// device already holds it from earlier; walking past a step with Next does
/// not fill the bar.
///
/// Setup is all or nothing (see `onboarding_providers.dart`): a failure leaves
/// nothing half done and the same screen offers another try. Skip changes
/// nothing and is available on every step. Run again from Settings.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_domain/tf_domain.dart' show Priority;
import 'package:tf_ui/tf_ui.dart';

import '../../di/locale_providers.dart';
import '../../di/platform.dart';
import '../../di/theme_providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import '../settings/data_backup/confirm_dialog.dart';
import '../settings/appearance/theme_picker.dart' show ThemeCard;
import '../settings/data_backup/shared_widgets.dart';
import 'module_chooser.dart';
import 'modules.dart';
import 'onboarding_providers.dart';

/// The number of steps, for the rail.
const int onboardingSteps = 4;

/// How many real choices are made, of how many (P13-T02). [language] counts
/// only when a language was chosen on this device: it is then a choice made,
/// never one still owed.
({int made, int total}) onboardingChoices({
  required bool language,
  required bool focus,
  required bool look,
  required bool modules,
}) {
  var made = 0;
  if (language) made++;
  if (focus) made++;
  if (look) made++;
  if (modules) made++;
  return (made: made, total: 3 + (language ? 1 : 0));
}

/// The themes the look step offers: the first of each group except the
/// earlier looks (fewer choices up front), plus the one in use when it is
/// not among them.
List<TfPalette> onboardingLooks(String currentId) {
  final looks = [
    for (final (group, palettes) in TfPalettes.grouped())
      if (group != TfPaletteGroup.previous) palettes.first,
  ];
  final current = TfPalettes.byId(currentId);
  if (current != null && !looks.contains(current)) looks.add(current);
  return looks;
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  final Set<SetupFocus> _focus = {};
  ModuleSelection? _selection;
  bool _sample = false;
  bool _lookPicked = false;
  bool _modulesEdited = false;
  bool _busy = false;
  bool _failed = false;
  double? _progress;

  /// What the module list shows: the person's edits, else what is stored now
  /// (everything on a first run, the earlier choice on a re-run).
  ModuleSelection get _current =>
      _selection ??
      ref.read(moduleSelectionProvider).asData?.value ??
      ModuleSelection.all;

  void _toggleFocus(SetupFocus f, bool on) {
    setState(() {
      if (on) {
        _focus.add(f);
      } else {
        _focus.remove(f);
      }
      // The starting point follows the choice; the next step still lets the
      // person change every box.
      _selection = ModuleSelection.forFocus(_focus);
    });
  }

  SampleDataLabels _labels(AppLocalizations l10n) => SampleDataLabels(
        projectName: l10n.onboardSampleProject,
        tasks: [
          SampleTask(l10n.onboardSampleTask1, dayOffset: 0),
          SampleTask(l10n.onboardSampleTask2, dayOffset: 1),
          SampleTask(l10n.onboardSampleTask3, dayOffset: 2),
          SampleTask(l10n.onboardSampleTask4, priority: Priority.high),
          SampleTask(l10n.onboardSampleTask5),
        ],
      );

  Future<void> _finish() async {
    if (_busy) return;
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _failed = false;
      _progress = null;
    });
    try {
      await ref.read(onboardingActionsProvider).complete(
            selection: _current,
            sample: _sample ? _labels(l10n) : null,
            onProgress: (done, total) {
              if (mounted) setState(() => _progress = done / total);
            },
          );
      if (mounted) context.go(destinationPath(TfDestination.today));
    } on Object {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _skip() async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.onboardSkipTitle,
      body: l10n.onboardSkipBody,
      confirmLabel: l10n.onboardSkipConfirm,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(onboardingActionsProvider).skip();
      if (mounted) context.go(destinationPath(TfDestination.today));
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _restore() async {
    // Starting from a backup is a way of finishing setup: the module choice
    // stays as it is and nothing is created.
    try {
      await ref.read(onboardingActionsProvider).skip();
    } on Object {
      // Going to the restore screen is still right.
    }
    if (mounted) {
      context.go('${destinationPath(TfDestination.settings)}/$dataBackupPath');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final android = ref.watch(platformKindProvider) == TfPlatformKind.android;
    final last = _step == onboardingSteps - 1;
    // A computer window gets two columns: the choices, and a quiet preview of
    // the Today screen they lead to. A phone and a narrow window keep one.
    final wide = !android && MediaQuery.sizeOf(context).width >= 960;
    final earlier = ref.watch(onboardingEarlierChoicesProvider).asData?.value;
    final choices = onboardingChoices(
      language: !ref.watch(languageProvider).followsSystem,
      focus: _focus.isNotEmpty,
      look: _lookPicked || (earlier?.theme ?? false),
      modules: _modulesEdited || (earlier?.modules ?? false),
    );

    final Widget body = switch (_step) {
      0 => _FocusStep(focus: _focus, onChanged: _toggleFocus),
      1 => _LookStep(
          selectedId: ref.watch(themeProvider),
          onPicked: (p) {
            setState(() => _lookPicked = true);
            // Applied at once, like Settings; a failed write puts the old
            // theme back by itself.
            unawaited(
              ref
                  .read(themeProvider.notifier)
                  .setPalette(p.id)
                  .catchError((Object _) {}),
            );
          },
        ),
      2 => _ModulesStep(
          selection: _current,
          onChanged: (m, on) => setState(() {
            _modulesEdited = true;
            _selection = _current.withEnabled(m, on);
          }),
        ),
      _ => _ReadyStep(
          selection: _current,
          sample: _sample,
          onSample: (v) => setState(() => _sample = v),
          failed: _failed,
          busy: _busy,
          progress: _progress,
        ),
    };

    final controlsRow = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: TfSpacing.s3,
      runSpacing: TfSpacing.s3,
      children: [
        if (_step == 0)
          TfButton.tertiary(
            label: l10n.onboardRestore,
            onPressed: () => unawaited(_restore()),
          )
        else
          TfButton.secondary(
            label: l10n.onboardBack,
            onPressed: _busy ? null : () => setState(() => _step--),
          ),
        TfButton.primary(
          label: last ? l10n.onboardFinish : l10n.onboardNext,
          onPressed: _busy
              ? null
              : last
                  ? () => unawaited(_finish())
                  : () => setState(() => _step++),
          disabledReason: _busy ? l10n.onboardWorking : null,
        ),
      ],
    );

    return Scaffold(
      key: const ValueKey('onboarding-screen'),
      backgroundColor: c.background,
      body: SafeArea(
        child: Align(
          alignment: android ? Alignment.topCenter : Alignment.center,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: wide
                  ? 1040
                  : android
                      ? 720
                      : 640,
            ),
            child: Padding(
              padding: const EdgeInsets.all(TfSpacing.s6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                      builder: (context, box) => Row(
                            children: [
                              Expanded(
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    l10n.onboardStepOf(
                                        _step + 1, onboardingSteps),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                              // Wraps inside half the row (a long label at a big
                              // text scale) instead of overflowing beside the step.
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: box.maxWidth * 0.5,
                                ),
                                // IntrinsicWidth: a button given a bounded width would
                                // fill it, not size to its label.
                                child: IntrinsicWidth(
                                  child: TfButton.tertiary(
                                    label: l10n.onboardSkip,
                                    onPressed:
                                        _busy ? null : () => unawaited(_skip()),
                                  ),
                                ),
                              ),
                            ],
                          )),
                  Text(
                    l10n.onboardChoicesMade(choices.made, choices.total),
                    key: const ValueKey('onboarding-choices'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: TfSpacing.s2),
                  ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(TfRadius.sm),
                      child: LinearProgressIndicator(
                        key: const ValueKey('onboarding-progress'),
                        value: choices.made / choices.total,
                        minHeight: 4,
                        backgroundColor: c.surfaceSubtle,
                        color: c.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: TfSpacing.s6),
                  if (wide)
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: SingleChildScrollView(
                                    key: ValueKey('onboarding-step-$_step'),
                                    child: body,
                                  ),
                                ),
                                const SizedBox(height: TfSpacing.s4),
                                controlsRow,
                              ],
                            ),
                          ),
                          const SizedBox(width: TfSpacing.s8),
                          Expanded(
                            flex: 4,
                            // A picture only: at a big text size it would
                            // overflow the window and costs room the choices
                            // need, so it stays out.
                            child: MediaQuery.textScalerOf(context).scale(16) /
                                        16 >
                                    1.3
                                ? const SizedBox.shrink()
                                : const Align(
                                    alignment: Alignment.topCenter,
                                    child: _TodayPreview(),
                                  ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    Expanded(
                      child: SingleChildScrollView(
                        key: ValueKey('onboarding-step-$_step'),
                        child: body,
                      ),
                    ),
                    const SizedBox(height: TfSpacing.s4),
                    controlsRow,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FocusStep extends StatelessWidget {
  const _FocusStep({required this.focus, required this.onChanged});

  final Set<SetupFocus> focus;
  final void Function(SetupFocus focus, bool on) onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    String name(SetupFocus f) => switch (f) {
          SetupFocus.work => l10n.onboardFocusWork,
          SetupFocus.personal => l10n.onboardFocusPersonal,
          SetupFocus.study => l10n.onboardFocusStudy,
        };
    String hint(SetupFocus f) => switch (f) {
          SetupFocus.work => l10n.onboardFocusWorkHint,
          SetupFocus.personal => l10n.onboardFocusPersonalHint,
          SetupFocus.study => l10n.onboardFocusStudyHint,
        };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.onboardWelcomeTitle,
            style: theme.textTheme.headlineLarge,
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        Text(l10n.onboardWelcomeBody, style: theme.textTheme.bodyLarge),
        const SizedBox(height: TfSpacing.s6),
        SubHeading(l10n.onboardFocusTitle),
        const SizedBox(height: TfSpacing.s3),
        for (final f in SetupFocus.values)
          Padding(
            key: ValueKey('focus-${f.name}'),
            padding: const EdgeInsets.only(bottom: TfSpacing.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TfCheckbox(
                  value: focus.contains(f),
                  label: name(f),
                  onChanged: (v) => onChanged(f, v ?? false),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: TfCheckbox.boxSize + TfSpacing.s3,
                    top: TfSpacing.s1,
                  ),
                  child: Text(
                    hint(f),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _LookStep extends StatelessWidget {
  const _LookStep({required this.selectedId, required this.onPicked});

  final String selectedId;
  final ValueChanged<TfPalette> onPicked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.onboardLookTitle,
            style: theme.textTheme.headlineLarge,
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        Text(l10n.onboardLookBody, style: theme.textTheme.bodyLarge),
        const SizedBox(height: TfSpacing.s5),
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: l10n.appearPaletteLabel,
          child: FocusTraversalGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final p in onboardingLooks(selectedId))
                  Padding(
                    padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                    child: ThemeCard(
                      palette: p,
                      selected: p.id == selectedId,
                      onTap: () => onPicked(p),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ModulesStep extends StatelessWidget {
  const _ModulesStep({required this.selection, required this.onChanged});

  final ModuleSelection selection;
  final void Function(AppModule module, bool enabled) onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.onboardModulesTitle,
            style: theme.textTheme.headlineLarge,
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        Text(l10n.onboardModulesBody, style: theme.textTheme.bodyLarge),
        const SizedBox(height: TfSpacing.s2),
        Text(
          l10n.onboardModulesAlways,
          style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s5),
        ModuleChooser(selection: selection, onChanged: onChanged),
      ],
    );
  }
}

class _ReadyStep extends StatelessWidget {
  const _ReadyStep({
    required this.selection,
    required this.sample,
    required this.onSample,
    required this.failed,
    required this.busy,
    required this.progress,
  });

  final ModuleSelection selection;
  final bool sample;
  final ValueChanged<bool> onSample;
  final bool failed;
  final bool busy;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.onboardReadyTitle,
            style: theme.textTheme.headlineLarge,
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        Text(
          l10n.onboardReadySummary(
            selection.enabledCount,
            AppModule.values.length,
          ),
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(
          l10n.onboardReadyChangeLater,
          style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s6),
        SubHeading(l10n.onboardSampleTitle),
        const SizedBox(height: TfSpacing.s2),
        Text(
          l10n.onboardSampleBody,
          style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s3),
        TfToggle(
          value: sample,
          label: l10n.onboardSampleToggle,
          onChanged: busy ? null : onSample,
        ),
        if (busy) ...[
          const SizedBox(height: TfSpacing.s5),
          Semantics(
            liveRegion: true,
            label: l10n.onboardWorking,
            child: LinearProgressIndicator(value: progress, minHeight: 4),
          ),
        ],
        if (failed) ...[
          const SizedBox(height: TfSpacing.s5),
          InlineNotice(isError: true, text: l10n.onboardFailed),
        ],
      ],
    );
  }
}

/// A still picture of Today made of the real components and the sample tasks'
/// own words, so the first screen shows where the choices lead. Not
/// interactive and hidden from assistive technology: it is decoration.
class _TodayPreview extends StatelessWidget {
  const _TodayPreview();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final tasks = [
      l10n.onboardSampleTask1,
      l10n.onboardSampleTask2,
      l10n.onboardSampleTask3,
      l10n.onboardSampleTask4,
    ];
    return ExcludeSemantics(
      child: IgnorePointer(
        child: ConstrainedBox(
          key: const ValueKey('onboarding-preview'),
          constraints: const BoxConstraints(maxWidth: 400),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.borderDivider),
              borderRadius: BorderRadius.circular(TfRadius.lg),
            ),
            child: Padding(
              padding: const EdgeInsets.all(TfSpacing.s5),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      // The today rule, as on the real screen: the signal.
                      Container(
                        width: 24,
                        height: 2,
                        color: TfPaletteTheme.of(context).signal.fill(c),
                      ),
                      const SizedBox(width: TfSpacing.s3),
                      Text(
                        l10n.todayTitle,
                        style: theme.textTheme.headlineMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: TfSpacing.s4),
                  for (final t in tasks)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: c.borderDivider),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: TfSpacing.s3,
                        ),
                        child: TfCheckbox(
                          value: false,
                          label: t,
                          onChanged: (_) {},
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
