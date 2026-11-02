/// The water and steps controls of one day: a progress ring, the figure
/// against its goal, and the way to change it. Shared by the hub cards and the
/// Water and steps screen.
///
/// Water changes by a glass at a time and shows the new count at once (a failed
/// write puts it back and says so). Steps are typed: there is no health
/// platform behind them (SI S-44 note). A ring is a picture; the same figure is
/// always written beside it.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../habits/habit_widgets.dart' show ProgressRing;
import 'wellness_actions.dart';
import 'wellness_labels.dart';
import 'wellness_model.dart';
import 'wellness_providers.dart';

/// Largest step count accepted for one day.
const int maxStepsPerDay = 200000;

/// Largest water count accepted for one day.
const int maxWaterPerDay = 99;

class WaterControl extends ConsumerWidget {
  const WaterControl({
    super.key,
    required this.date,
    required this.row,
    required this.goal,
    required this.actions,
  });

  final LocalDate date;
  final WellnessDayRow? row;
  final int goal;
  final WellnessActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final entry = ref.watch(pendingCountsProvider)[countKey('water', date)];
    final shown = entry?.value ?? row?.waterCount ?? 0;
    final met = goal > 0 && shown >= goal;
    final label = l10n.wellWaterLabel(shown, goal);
    return Row(
      children: [
        ProgressRing(
          value: goalFraction(shown, goal),
          size: 88,
          stroke: 8,
          color: metricColour(c, WellnessMetric.water),
          semanticLabel: label,
          child: Text(
            key: const ValueKey('water-count'),
            '$shown',
            style: theme.textTheme.titleLarge,
          ),
        ),
        const SizedBox(width: TfSpacing.s5),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                key: const ValueKey('water-label'),
                label,
                style: theme.textTheme.titleSmall,
              ),
              if (met)
                Text(
                  l10n.wellGoalReached,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.successText,
                  ),
                ),
              const SizedBox(height: TfSpacing.s2),
              Wrap(
                spacing: TfSpacing.s2,
                children: [
                  TfIconButton(
                    icon: Icons.remove,
                    semanticLabel: l10n.wellWaterLess,
                    onPressed: shown <= 0
                        ? null
                        : () => actions.setWater(date, shown - 1),
                  ),
                  TfIconButton(
                    icon: TfIcons.add,
                    semanticLabel: l10n.wellWaterMore,
                    onPressed: shown >= maxWaterPerDay
                        ? null
                        : () => actions.setWater(date, shown + 1),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class StepsControl extends ConsumerStatefulWidget {
  const StepsControl({
    super.key,
    required this.date,
    required this.row,
    required this.goal,
    required this.actions,
  });

  final LocalDate date;
  final WellnessDayRow? row;
  final int goal;
  final WellnessActions actions;

  @override
  ConsumerState<StepsControl> createState() => _StepsControlState();
}

class _StepsControlState extends ConsumerState<StepsControl> {
  late final TextEditingController _field =
      TextEditingController(text: _text(widget.row?.steps));
  bool _touched = false;
  String? _error;

  static String _text(int? steps) =>
      steps == null || steps == 0 ? '' : '$steps';

  @override
  void didUpdateWidget(StepsControl old) {
    super.didUpdateWidget(old);
    if (!_touched && old.row?.steps != widget.row?.steps) {
      _field.text = _text(widget.row?.steps);
    }
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  int? get _typed {
    final t = _field.text.trim();
    if (t.isEmpty) return 0;
    final n = int.tryParse(t);
    return n == null || n < 0 || n > maxStepsPerDay ? null : n;
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final n = _typed;
    if (n == null) {
      setState(() => _error = l10n.wellStepsError);
      return;
    }
    setState(() => _error = null);
    final ok = await widget.actions.setSteps(widget.date, n);
    if (!mounted) return;
    if (ok) setState(() => _touched = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final entry =
        ref.watch(pendingCountsProvider)[countKey('steps', widget.date)];
    final shown = entry?.value ?? widget.row?.steps ?? 0;
    final met = widget.goal > 0 && shown >= widget.goal;
    final label = l10n.wellStepsLabel(
      groupedNumber(context, shown),
      groupedNumber(context, widget.goal),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ProgressRing(
              value: goalFraction(shown, widget.goal),
              size: 88,
              stroke: 8,
              color: metricColour(c, WellnessMetric.steps),
              semanticLabel: label,
              child: Text(
                key: const ValueKey('steps-count'),
                groupedNumber(context, shown),
                style: theme.textTheme.titleSmall,
              ),
            ),
            const SizedBox(width: TfSpacing.s5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    key: const ValueKey('steps-label'),
                    label,
                    style: theme.textTheme.titleSmall,
                  ),
                  if (met)
                    Text(
                      l10n.wellGoalReached,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: c.successText,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        TfFormField(
          label: l10n.wellStepsField,
          errorText: _error,
          reserveErrorSpace: false,
          child: TfTextField(
            controller: _field,
            semanticLabel: l10n.wellStepsField,
            hintText: l10n.wellStepsHint,
            hasError: _error != null,
            reserveErrorSpace: false,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {
              _touched = true;
              _error = null;
            }),
            onSubmitted: (_) => _save(),
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TfButton.primary(
            label: l10n.wellStepsSave,
            onPressed: _save,
          ),
        ),
      ],
    );
  }
}
