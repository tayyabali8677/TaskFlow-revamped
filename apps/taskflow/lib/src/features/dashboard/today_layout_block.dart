/// The Today layout choice on Settings, Appearance (P12-T06): Simple,
/// Balanced, Full dashboard or Custom, each with one line on what it shows.
/// The same preference as the layout menu on Today.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../settings/settings_page.dart';
import 'dashboard_board.dart' show chooseTodayLayout;
import 'dashboard_labels.dart';
import 'dashboard_model.dart';
import 'today_board_providers.dart';

class TodayLayoutBlock extends ConsumerWidget {
  const TodayLayoutBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final current = ref.watch(todayBoardProvider).layout;
    return SettingsBlock(
      key: const ValueKey('appearance-today-layout'),
      title: l10n.tdashLayoutLabel,
      body: l10n.tdashLayoutSettingsBody,
      child: TfRadioGroup<TodayLayout>(
        semanticLabel: l10n.tdashLayoutLabel,
        groupValue: current,
        onChanged: (l) => chooseTodayLayout(context, ref, l),
        children: [
          for (final l in TodayLayout.values)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TfRadio<TodayLayout>(
                    key: ValueKey('today-layout-${l.name}'),
                    value: l,
                    label: todayLayoutName(l10n, l),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: TfSpacing.s7,
                    ),
                    child: Text(
                      todayLayoutDescription(l10n, l),
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: c.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
