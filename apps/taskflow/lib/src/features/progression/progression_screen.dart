/// The progression destination (S-70 to S-76): one page with six sections as
/// tabs. Character, cards, the 66-day program, achievements, seasons and
/// records. The tabs are routes (`/rpg`, `/rpg/collection`, ...), so a section
/// can be linked to and the back button leaves one section for the last.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'achievements_screen.dart';
import 'character_screen.dart';
import 'collection_screen.dart';
import 'program_screen.dart';
import 'records_screen.dart';
import 'seasons_screen.dart';

/// The section [tab] inside the shared page frame.
class ProgressionScreen extends StatelessWidget {
  const ProgressionScreen({super.key, required this.tab});

  final ProgressionTab tab;

  @override
  Widget build(BuildContext context) {
    return ProgressionPage(
      tab: tab,
      children: switch (tab) {
        ProgressionTab.character => const [CharacterSections()],
        ProgressionTab.cards => const [CardsSection()],
        ProgressionTab.program => const [ProgramSection()],
        ProgressionTab.achievements => const [AchievementsSection()],
        ProgressionTab.seasons => const [SeasonsSection()],
        ProgressionTab.records => const [RecordsSection()],
      },
    );
  }
}

String progressionTabLabel(AppLocalizations l10n, ProgressionTab tab) =>
    switch (tab) {
      ProgressionTab.character => l10n.rpgTabCharacter,
      ProgressionTab.cards => l10n.rpgTabCards,
      ProgressionTab.program => l10n.rpgTabProgram,
      ProgressionTab.achievements => l10n.rpgTabAchievements,
      ProgressionTab.seasons => l10n.rpgTabSeasons,
      ProgressionTab.records => l10n.rpgTabRecords,
    };

/// Title, tabs and one scrolling column of [children].
class ProgressionPage extends StatelessWidget {
  const ProgressionPage({
    super.key,
    required this.tab,
    required this.children,
  });

  final ProgressionTab tab;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: ListView(
          key: ValueKey('progression-${tab.name}'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s8),
          children: [
            Semantics(
              header: true,
              child: Text(l10n.rpgTitle, style: theme.textTheme.headlineLarge),
            ),
            const SizedBox(height: TfSpacing.s4),
            TfTabs(
              semanticLabel: l10n.rpgTabsLabel,
              tabs: [
                for (final t in ProgressionTab.values)
                  TfTab(label: progressionTabLabel(l10n, t)),
              ],
              selectedIndex: tab.index,
              onChanged: (i) {
                final next = ProgressionTab.values[i];
                if (next != tab) RpgRoute(next).go(context);
              },
            ),
            const SizedBox(height: TfSpacing.s5),
            ...children,
          ],
        ),
      ),
    );
  }
}
