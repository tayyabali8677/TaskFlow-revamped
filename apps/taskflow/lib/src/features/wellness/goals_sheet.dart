/// The daily goals sheet: water, steps and sleep (SI S-42 and S-44 "set a
/// goal"). The goals are kept on this device.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/forms/unsaved_guard.dart';
import '../../l10n/l10n.dart';
import 'wellness_actions.dart';
import 'wellness_model.dart';
import 'wellness_providers.dart';

/// Whole minutes of a sleep goal typed in hours ("8", "7.5", "7,5"), or null
/// when it is not a number from 1 minute up to 16 hours.
int? parseSleepGoalMinutes(String text) {
  final hours = double.tryParse(text.trim().replaceAll(',', '.'));
  if (hours == null || !hours.isFinite) return null;
  final minutes = (hours * 60).round();
  return minutes < 1 || minutes > maxSleepGoalMinutes ? null : minutes;
}

/// A sleep goal in hours as typed back into the field: 450 is "7.5".
String sleepGoalHoursText(int minutes) {
  final text = (minutes / 60).toStringAsFixed(2);
  return text.replaceFirst(RegExp(r'\.?0+$'), '');
}

/// A whole number from 1 to [max], or null.
int? parseGoalNumber(String text, int max) {
  final n = int.tryParse(text.trim());
  return n == null || n < 1 || n > max ? null : n;
}

/// Opens the goals sheet. Resolves with true when goals were saved.
Future<bool?> openGoalsSheet(BuildContext context) {
  final l10n = context.l10n;
  return showTfPanel<bool>(
    context,
    title: l10n.wellGoalsTitle,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.wellGoalsResize,
    compact: TfPanelCompact.bottomSheet,
    builder: (ctx) => const GoalsSheet(),
  );
}

class GoalsSheet extends ConsumerStatefulWidget {
  const GoalsSheet({super.key});

  @override
  ConsumerState<GoalsSheet> createState() => _GoalsSheetState();
}

class _GoalsSheetState extends ConsumerState<GoalsSheet> {
  late final WellnessGoals _initial = ref.read(goalsOrDefaultProvider);
  late final TextEditingController _water =
      TextEditingController(text: '${_initial.waterGlasses}');
  late final TextEditingController _steps =
      TextEditingController(text: '${_initial.steps}');
  late final TextEditingController _sleep =
      TextEditingController(text: sleepGoalHoursText(_initial.sleepMinutes));
  late final WellnessActions _actions = WellnessActions(context, ref);
  String? _waterError;
  String? _stepsError;
  String? _sleepError;
  bool _saving = false;

  @override
  void dispose() {
    _water.dispose();
    _steps.dispose();
    _sleep.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _water.text != '${_initial.waterGlasses}' ||
      _steps.text != '${_initial.steps}' ||
      _sleep.text != sleepGoalHoursText(_initial.sleepMinutes);

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    final water = parseGoalNumber(_water.text, maxWaterGoal);
    final steps = parseGoalNumber(_steps.text, maxStepsGoal);
    final sleep = parseSleepGoalMinutes(_sleep.text);
    setState(() {
      _waterError =
          water == null ? l10n.wellGoalsErrorNumber(maxWaterGoal) : null;
      _stepsError =
          steps == null ? l10n.wellGoalsErrorNumber(maxStepsGoal) : null;
      _sleepError = sleep == null ? l10n.wellGoalsErrorSleep : null;
    });
    if (water == null || steps == null || sleep == null) return false;
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    final ok = await _actions.saveGoals(
      WellnessGoals(waterGlasses: water, steps: steps, sleepMinutes: sleep),
    );
    if (!mounted) return false;
    setState(() => _saving = false);
    if (!ok) return false;
    navigator.pop(true);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: _save,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(TfSpacing.s5),
              children: [
                Text(
                  l10n.wellGoalsNote,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: c.textSecondary,
                      ),
                ),
                const SizedBox(height: TfSpacing.s4),
                TfFormField(
                  label: l10n.wellGoalWater,
                  errorText: _waterError,
                  child: TfTextField(
                    controller: _water,
                    autofocus: true,
                    semanticLabel: l10n.wellGoalWater,
                    hasError: _waterError != null,
                    reserveErrorSpace: false,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() => _waterError = null),
                  ),
                ),
                TfFormField(
                  label: l10n.wellGoalSteps,
                  errorText: _stepsError,
                  child: TfTextField(
                    controller: _steps,
                    semanticLabel: l10n.wellGoalSteps,
                    hasError: _stepsError != null,
                    reserveErrorSpace: false,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() => _stepsError = null),
                  ),
                ),
                TfFormField(
                  label: l10n.wellGoalSleep,
                  errorText: _sleepError,
                  child: TfTextField(
                    controller: _sleep,
                    semanticLabel: l10n.wellGoalSleep,
                    hasError: _sleepError != null,
                    reserveErrorSpace: false,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() => _sleepError = null),
                    onSubmitted: (_) => _save(),
                  ),
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.borderDivider)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(TfSpacing.s4),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: TfSpacing.s3,
                runSpacing: TfSpacing.s3,
                children: [
                  TfButton.secondary(
                    label: l10n.wellCancel,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  TfButton.primary(
                    label: l10n.wellGoalsSave,
                    onPressed: _saving ? null : () => _save(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
