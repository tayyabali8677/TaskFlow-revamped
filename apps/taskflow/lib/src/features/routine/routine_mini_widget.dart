/// Today's routine on the Today screen: the day's items with their check or
/// stepper, a count, and a way into the full Routine screen.
///
/// It reads only [routineBoardProvider] for today, so Today does not import
/// anything of the routine feature but this widget. It shows nothing while
/// loading, on an error, or when there are no items: Today must not gain an
/// empty box or a second error state because of an optional feature.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../habits/habit_labels.dart';
import '../projects/entity_style.dart';
import 'routine_actions.dart';
import 'routine_form.dart';
import 'routine_model.dart';
import 'routine_providers.dart';
import 'routine_widgets.dart';

class RoutineMiniWidget extends ConsumerStatefulWidget {
  const RoutineMiniWidget({super.key});

  @override
  ConsumerState<RoutineMiniWidget> createState() => _RoutineMiniWidgetState();
}

class _RoutineMiniWidgetState extends ConsumerState<RoutineMiniWidget> {
  late final RoutineActions _actions = RoutineActions(context, ref);

  Future<void> _editValue(RoutineItemModel model) async {
    final value = await showSetValueDialog(
      context,
      name: model.item.name,
      current: _actions.shownValue(model),
      target: model.item.target,
    );
    if (value == null || !mounted) return;
    await _actions.setValue(model, value);
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    final board = ref.watch(routineBoardProvider(today));
    ref.listen(routineBoardProvider(today), (_, next) {
      if (next.hasValue) ref.read(pendingRoutineProvider.notifier).settle();
    });
    final data = board.value;
    if (data == null || data.items.isEmpty) return const SizedBox.shrink();

    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final pending = ref.watch(pendingRoutineProvider);

    return Padding(
      key: const ValueKey('routine-mini'),
      padding: const EdgeInsets.only(bottom: TfSpacing.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: TfSpacing.s3,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.routineMiniTitle,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              Text(
                l10n.routineMiniCount(data.completeCount, data.items.length),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: c.textSecondary,
                ),
              ),
              TfButton.tertiary(
                label: l10n.routineMiniOpen,
                onPressed: () => const RoutineRoute().go(context),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s2),
          for (final model in data.items)
            Padding(
              key: ValueKey('routine-mini-${model.item.id}'),
              padding: const EdgeInsets.symmetric(vertical: TfSpacing.s1),
              child: Row(
                children: [
                  Icon(
                    habitIcon(model.item.icon),
                    size: TfIcons.dense,
                    color: entityColour(model.item.colour) ?? c.textSecondary,
                  ),
                  const SizedBox(width: TfSpacing.s3),
                  Expanded(
                    child: Text(
                      model.item.name,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  RoutineControl(
                    model: model,
                    shown:
                        pending[routineKey(model.item.id, model.date)]?.value ??
                            model.value,
                    pending: (pending[routineKey(model.item.id, model.date)]
                                ?.inFlight ??
                            0) >
                        0,
                    onToggle: () => _actions.toggle(model),
                    onStep: (d) => _actions.step(model, d),
                    onEdit: () => _editValue(model),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
