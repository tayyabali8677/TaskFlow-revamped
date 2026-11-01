/// The overflow menu of a project, area or tag: a popover on desktop, a bottom
/// sheet on Android (03 O-63), opened from a visible "more" button so nothing
/// depends on hover or right-click.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

/// Opens [entries] anchored to [anchor] (the button's context).
Future<void> showEntityMenu(
  BuildContext context, {
  required BuildContext anchor,
  required List<TfMenuEntry> entries,
  required String label,
  String? sheetTitle,
}) {
  if (tfIsTouchPlatform(context)) {
    return showTfMenuSheet(
      context,
      entries: entries,
      semanticLabel: label,
      dismissLabel: context.l10n.commonClose,
      title: sheetTitle,
    );
  }
  return showTfMenu(
    context,
    entries: entries,
    semanticLabel: label,
    anchor: anchor,
  );
}

/// The "more" icon button that opens an entity menu.
class EntityMenuButton extends StatelessWidget {
  const EntityMenuButton({
    super.key,
    required this.label,
    required this.entriesBuilder,
    this.sheetTitle,
  });

  /// Accessible name, for example "Actions for Launch".
  final String label;
  final List<TfMenuEntry> Function() entriesBuilder;
  final String? sheetTitle;

  @override
  Widget build(BuildContext context) => Builder(
        builder: (anchor) => TfIconButton(
          icon: TfIcons.more,
          semanticLabel: label,
          tooltip: label,
          onPressed: () => showEntityMenu(
            context,
            anchor: anchor,
            entries: entriesBuilder(),
            label: label,
            sheetTitle: sheetTitle,
          ),
        ),
      );
}
