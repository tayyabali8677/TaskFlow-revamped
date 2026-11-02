/// The timer's settings sheet (O-57): a preset, three lengths, when the long
/// break comes, whether phases follow each other on their own, and the daily
/// goal. Opened from the hub; saving applies to the next phase.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'focus_actions.dart';

/// Longest a phase may be, in minutes: four hours.
const int focusMaxPhaseMinutes = 240;

/// Largest daily goal, in minutes: a whole day.
const int focusMaxGoalMinutes = 24 * 60;

/// The choices for "long break after".
const List<int> focusLongBreakEveryChoices = [2, 3, 4, 5, 6];

/// Opens the sheet over [context]; saves through [FocusActions] when the
/// person presses Save. Resolves to whether something was saved.
Future<bool> showFocusSettings(
  BuildContext context,
  WidgetRef ref, {
  required FocusSettings settings,
  required int goalMinutes,
}) async {
  final l10n = context.l10n;
  final result = await showTfSheet<_Result>(
    context,
    title: l10n.focusSettingsTitle,
    dismissLabel: l10n.commonClose,
    builder: (ctx) =>
        _SettingsForm(settings: settings, goalMinutes: goalMinutes),
  );
  if (result == null || !context.mounted) return false;
  return FocusActions(context, ref)
      .saveSettings(result.settings, result.goalMinutes);
}

final class _Result {
  const _Result(this.settings, this.goalMinutes);

  final FocusSettings settings;
  final int goalMinutes;
}

class _SettingsForm extends StatefulWidget {
  const _SettingsForm({required this.settings, required this.goalMinutes});

  final FocusSettings settings;
  final int goalMinutes;

  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  late int? _work = widget.settings.workMinutes;
  late int? _short = widget.settings.shortBreakMinutes;
  late int? _long = widget.settings.longBreakMinutes;
  late int _every = widget.settings.longBreakEvery;
  late bool _auto = widget.settings.autoAdvance;
  late int? _goal = widget.goalMinutes;

  /// Bumped when a preset rewrites the lengths, so the fields show them.
  int _generation = 0;

  static bool _phaseOk(int? v) =>
      v != null && v >= 1 && v <= focusMaxPhaseMinutes;

  bool get _valid =>
      _phaseOk(_work) &&
      _phaseOk(_short) &&
      _phaseOk(_long) &&
      _goal != null &&
      _goal! >= 1 &&
      _goal! <= focusMaxGoalMinutes;

  FocusSettings? _preset() {
    for (final p in [
      FocusSettings.classic,
      FocusSettings.short,
      FocusSettings.deep,
      FocusSettings.ninety,
    ]) {
      if (p.workMinutes == _work &&
          p.shortBreakMinutes == _short &&
          p.longBreakMinutes == _long) {
        return p;
      }
    }
    return null;
  }

  void _usePreset(FocusSettings p) {
    setState(() {
      _work = p.workMinutes;
      _short = p.shortBreakMinutes;
      _long = p.longBreakMinutes;
      _generation++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final current = _preset();
    final presets = <(FocusSettings, String)>[
      (FocusSettings.classic, l10n.focusPresetClassic),
      (FocusSettings.short, l10n.focusPresetShort),
      (FocusSettings.deep, l10n.focusPresetDeep),
      (FocusSettings.ninety, l10n.focusPresetLong),
    ];

    Widget duration({
      required String keyName,
      required String label,
      required int? value,
      required ValueChanged<int?> onChanged,
      required int max,
      bool followsPreset = true,
    }) {
      final bad = value == null || value < 1 || value > max;
      return TfFormField(
        label: label,
        reserveErrorSpace: false,
        errorText: bad ? l10n.focusSettingsInvalid : null,
        child: TfDurationField(
          key: ValueKey(followsPreset ? '$keyName-$_generation' : keyName),
          value: value,
          onChanged: onChanged,
          invalidMessage: l10n.focusSettingsInvalid,
          semanticLabel: label,
          stepMinutes: 5,
          reserveErrorSpace: false,
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        TfSpacing.s5,
        TfSpacing.s2,
        TfSpacing.s5,
        TfSpacing.s5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.focusSettingsPresets, style: theme.textTheme.labelLarge),
          const SizedBox(height: TfSpacing.s2),
          Wrap(
            spacing: TfSpacing.s2,
            runSpacing: TfSpacing.s2,
            children: [
              for (final (preset, label) in presets)
                TfChip.selectable(
                  key: ValueKey('focus-preset-${preset.workMinutes}'),
                  label: label,
                  selected: identical(current, preset) || current == preset,
                  onSelectedChanged: (_) => _usePreset(preset),
                  maxWidth: 260,
                ),
            ],
          ),
          const SizedBox(height: TfSpacing.s4),
          duration(
            keyName: 'focus-work',
            label: l10n.focusSettingsWork,
            value: _work,
            max: focusMaxPhaseMinutes,
            onChanged: (v) => setState(() => _work = v),
          ),
          const SizedBox(height: TfSpacing.s3),
          duration(
            keyName: 'focus-short',
            label: l10n.focusSettingsShort,
            value: _short,
            max: focusMaxPhaseMinutes,
            onChanged: (v) => setState(() => _short = v),
          ),
          const SizedBox(height: TfSpacing.s3),
          duration(
            keyName: 'focus-long',
            label: l10n.focusSettingsLong,
            value: _long,
            max: focusMaxPhaseMinutes,
            onChanged: (v) => setState(() => _long = v),
          ),
          const SizedBox(height: TfSpacing.s4),
          Text(l10n.focusSettingsEvery, style: theme.textTheme.labelLarge),
          const SizedBox(height: TfSpacing.s2),
          TfSegmentedControl<int>(
            key: const ValueKey('focus-every'),
            semanticLabel: l10n.focusSettingsEvery,
            value: focusLongBreakEveryChoices.contains(_every)
                ? _every
                : focusLongBreakEveryChoices.last,
            segments: [
              for (final n in focusLongBreakEveryChoices)
                TfSegment(value: n, label: '$n'),
            ],
            onChanged: (n) => setState(() => _every = n),
          ),
          const SizedBox(height: TfSpacing.s4),
          TfToggle(
            key: const ValueKey('focus-auto'),
            value: _auto,
            label: l10n.focusSettingsAuto,
            onChanged: (v) => setState(() => _auto = v),
          ),
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s1),
            child: Text(
              l10n.focusSettingsAutoHelp,
              style:
                  theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          duration(
            keyName: 'focus-goal',
            followsPreset: false,
            label: l10n.focusSettingsGoal,
            value: _goal,
            max: focusMaxGoalMinutes,
            onChanged: (v) => setState(() => _goal = v),
          ),
          const SizedBox(height: TfSpacing.s3),
          Text(
            l10n.focusSettingsNote,
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: TfSpacing.s4),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TfButton.primary(
              key: const ValueKey('focus-settings-save'),
              label: l10n.focusSettingsSave,
              onPressed: _valid
                  ? () => Navigator.of(context).pop(
                        _Result(
                          FocusSettings(
                            workMinutes: _work!,
                            shortBreakMinutes: _short!,
                            longBreakMinutes: _long!,
                            longBreakEvery: _every,
                            autoAdvance: _auto,
                          ),
                          _goal!,
                        ),
                      )
                  : null,
              disabledReason: _valid ? null : l10n.focusSettingsInvalid,
            ),
          ),
        ],
      ),
    );
  }
}
