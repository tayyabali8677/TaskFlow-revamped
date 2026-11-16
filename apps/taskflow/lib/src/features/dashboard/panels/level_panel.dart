/// Level and XP (P12-T07): a compact side card, never a headline tile. Off by
/// default (no preset has it; the person adds it in Customise) and shown only
/// while the module that holds progress (Habits) is. Reads the existing
/// progression data; writes nothing.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart' show CharacterState;
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart' show rpgPath;
import '../../progression/progression_providers.dart';
import 'panel_frame.dart';

class LevelPanel extends ConsumerWidget {
  const LevelPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return TodayPanelFrame(
      key: const ValueKey('today-level'),
      title: l10n.dashwKindLevel,
      linkLabel: l10n.tdashPanelOpen,
      linkPath: rpgPath,
      child: ErrorBoundary<CharacterState>(
        value: ref.watch(characterProvider),
        level: ErrorBoundaryLevel.component,
        reportAs: 'TodayLevel',
        onRetry: () => ref.invalidate(characterProvider),
        loading: (_) => const PanelLoading(),
        data: (context, character) {
          final p = character.progress;
          final c = TfColorSet.of(context);
          final level = l10n.rpgLevel(character.level);
          final xp = l10n.rpgXpInLevel(p.current, p.needed);
          return Semantics(
            container: true,
            label: l10n.tdashLevelSemantics(level, xp),
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(level, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: TfSpacing.s2),
                PanelBar(value: p.needed <= 0 ? 0 : p.current / p.needed),
                const SizedBox(height: TfSpacing.s2),
                Text(
                  xp,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
