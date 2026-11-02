/// The controls of a routine item, shared by the Routine screen and the Today
/// widget: a round check for a check item, a stepper for a counter, and the
/// strip of recent days.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import '../habits/habit_widgets.dart';
import '../projects/entity_style.dart';
import 'routine_model.dart';

/// The check or the stepper of [model]'s item. [shown] is the value to draw
/// (the pending one while a write runs); [pending] dims the control.
class RoutineControl extends StatelessWidget {
  const RoutineControl({
    super.key,
    required this.model,
    required this.shown,
    required this.pending,
    required this.onToggle,
    required this.onStep,
    required this.onEdit,
  });

  final RoutineItemModel model;
  final int shown;
  final bool pending;
  final VoidCallback onToggle;
  final void Function(int delta) onStep;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = model.item;
    if (!model.isCounter) {
      return RoundCheck(
        checked: shown >= item.target,
        pending: pending,
        color: entityColour(item.colour),
        label: l10n.routineCheckLabel(item.name),
        onChanged: onToggle,
      );
    }
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final over = shown > item.target;
    final done = shown >= item.target;
    return Opacity(
      opacity: pending ? 0.6 : 1,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TfIconButton(
            icon: Icons.remove,
            semanticLabel: l10n.routineDecrease(item.name),
            onPressed: shown <= 0 ? null : () => onStep(-1),
          ),
          Semantics(
            container: true,
            excludeSemantics: true,
            button: true,
            label: l10n.routineValueEdit(item.name, shown, item.target),
            onTap: onEdit,
            child: TfInteractive(
              onActivate: onEdit,
              builder: (context, state) => DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(TfRadius.sm),
                  boxShadow: tfFocusRing(c, focused: state.focused),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 48),
                  child: Text(
                    key: ValueKey('routine-value-${item.id}'),
                    l10n.routineValueText(shown, item.target),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: done ? c.successText : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
          TfIconButton(
            icon: TfIcons.add,
            semanticLabel: l10n.routineIncrease(item.name),
            onPressed: () => onStep(1),
          ),
          if (over)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: TfSpacing.s2),
              child: TfBadge.label(
                label: l10n.routineOver(shown - item.target),
                variant: TfBadgeVariant.success,
              ),
            ),
        ],
      ),
    );
  }
}

/// A row of small dots for the last days of one item, oldest first. Tapping a
/// day calls [onDay] (the screen moves to that day to edit it).
class RoutineStrip extends StatelessWidget {
  const RoutineStrip({
    super.key,
    required this.cells,
    required this.selected,
    required this.target,
    required this.onDay,
    this.size = 18,
  });

  final List<RoutineDayCell> cells;
  final DateTime selected;
  final int target;
  final ValueChanged<RoutineDayCell> onDay;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < cells.length; i++) ...[
          if (i > 0) const SizedBox(width: TfSpacing.s2),
          Semantics(
            container: true,
            excludeSemantics: true,
            button: true,
            label: l10n.routineHistoryCell(
              dateTimeOf(cells[i].date),
              cells[i].value,
              target,
            ),
            onTap: () => onDay(cells[i]),
            child: TfInteractive(
              onActivate: () => onDay(cells[i]),
              skipTraversal: true,
              builder: (context, state) {
                final cell = cells[i];
                final isSelected = dateTimeOf(cell.date) == selected;
                return Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: switch (cell.state) {
                      RoutineDayState.complete => c.successFill,
                      RoutineDayState.partial => c.successSoft,
                      RoutineDayState.empty => null,
                    },
                    border: Border.all(
                      color: isSelected
                          ? c.primary
                          : switch (cell.state) {
                              RoutineDayState.complete => c.successFill,
                              RoutineDayState.partial => c.successText,
                              RoutineDayState.empty => c.borderInteractive,
                            },
                      width: isSelected ? 2 : 1.5,
                    ),
                    boxShadow: tfFocusRing(c, focused: state.focused),
                  ),
                  child: cell.state == RoutineDayState.complete
                      ? Icon(
                          TfIcons.check,
                          size: size * 0.62,
                          color: c.onPrimary,
                        )
                      : null,
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
