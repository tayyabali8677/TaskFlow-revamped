/// Colour and icon of an area, project or tag, shared by the three organisation
/// screens (P1-T15..T17).
///
/// A colour is stored as a `TfPaletteColour.key` ("copper"); data imported from
/// the old app may carry a `#rrggbb` string, which is shown but not offered
/// again by the picker. An icon is a key of `TfIcons.projectIcons`.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

final RegExp _hex = RegExp(r'^#?([0-9a-fA-F]{6})$');

/// The colour stored in [value], or null when none or unreadable.
Color? entityColour(String? value) {
  if (value == null || value.isEmpty) return null;
  final palette = TfPaletteColour.fromKey(value);
  if (palette != null) return palette.color;
  final match = _hex.firstMatch(value);
  if (match == null) return null;
  return Color(0xFF000000 | int.parse(match.group(1)!, radix: 16));
}

/// The key to store for [colour] (null clears it).
String? colourKey(Color? colour) => TfPaletteColour.fromColor(colour)?.key;

/// The icon for a stored key; the folder glyph when none or unknown.
IconData entityIcon(String? key) =>
    TfIcons.projectIcons[key] ?? TfIcons.destination[TfDestination.projects]!;

/// The spoken name of a palette colour.
String colourName(AppLocalizations l10n, TfPaletteColour colour) =>
    switch (colour) {
      TfPaletteColour.copper => l10n.projectsColourCopper,
      TfPaletteColour.blue => l10n.projectsColourBlue,
      TfPaletteColour.green => l10n.projectsColourGreen,
      TfPaletteColour.amber => l10n.projectsColourAmber,
      TfPaletteColour.purple => l10n.projectsColourPurple,
      TfPaletteColour.red => l10n.projectsColourRed,
      TfPaletteColour.slate => l10n.projectsColourSlate,
      TfPaletteColour.olive => l10n.projectsColourOlive,
      TfPaletteColour.grey => l10n.projectsColourGrey,
      TfPaletteColour.navy => l10n.projectsColourNavy,
    };

/// The spoken name of a project icon key.
String iconName(AppLocalizations l10n, String key) => switch (key) {
      'folder' => l10n.projectsIconFolder,
      'task_alt' => l10n.projectsIconTasks,
      'calendar_month' => l10n.projectsIconCalendar,
      'flag' => l10n.projectsIconFlag,
      'star' => l10n.projectsIconStar,
      'label' => l10n.projectsIconLabel,
      'category' => l10n.projectsIconCategory,
      'list_alt' => l10n.projectsIconList,
      'checklist' => l10n.projectsIconChecklist,
      'edit_note' => l10n.projectsIconNote,
      'menu_book' => l10n.projectsIconBook,
      'bolt' => l10n.projectsIconBolt,
      'insights' => l10n.projectsIconInsights,
      'directions_run' => l10n.projectsIconRun,
      'directions_walk' => l10n.projectsIconWalk,
      'local_fire_department' => l10n.projectsIconFire,
      'savings' => l10n.projectsIconSavings,
      'account_balance_wallet' => l10n.projectsIconWallet,
      _ => key,
    };

/// A small filled dot in an entity's colour (a quiet label, never a status).
/// Draws a hollow ring when the entity has no colour.
class ColourDot extends StatelessWidget {
  const ColourDot({super.key, required this.colour, this.size = 12});

  final Color? colour;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colour,
          border: Border.all(color: colour ?? c.borderStrong),
        ),
      ),
    );
  }
}
