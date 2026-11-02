/// The selection toolbar (S-10): "N selected" and the bulk actions.
///
/// Desktop: a bar anchored at the bottom of the list. Android: a contextual bar
/// at the top that replaces the screen header, with the common actions as icons
/// and the rest in an overflow menu (03 O-50); back exits the mode.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import 'bulk_actions.dart';

class BulkBar extends StatelessWidget {
  const BulkBar({
    super.key,
    required this.count,
    this.visibleCount,
    required this.buttons,
    required this.onClear,
    required this.onSelectAll,
    required this.onInvert,
    required this.compact,
  });

  final int count;

  /// Rows on screen (collapsed groups excluded), when known: the title then
  /// says how many of them are selected.
  final int? visibleCount;
  final List<BulkButton> buttons;
  final VoidCallback onClear;
  final VoidCallback onSelectAll;
  final VoidCallback onInvert;

  /// True on Android and narrow windows: icons plus an overflow menu.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final primary = compact ? buttons.take(3).toList() : buttons;
    final overflow = compact ? buttons.skip(3).toList() : <BulkButton>[];

    final selectEntries = <TfMenuEntry>[
      TfMenuItem(label: l10n.tasklistSelectAll, onSelected: onSelectAll),
      TfMenuItem(label: l10n.tasklistSelectInvert, onSelected: onInvert),
      TfMenuItem(label: l10n.tasklistSelectNone, onSelected: onClear),
    ];

    final title = Semantics(
      liveRegion: true,
      child: Text(
        visibleCount == null
            ? l10n.tasklistSelectedCount(count)
            : l10n.tasklistSelectedOfVisible(count, visibleCount!),
        style: text.labelLarge,
      ),
    );

    final overflowButton = Builder(
      builder: (ctx) => TfIconButton(
        icon: TfIcons.more,
        semanticLabel: l10n.tasklistBulkMore,
        onPressed: () => showTfMenu(
          ctx,
          semanticLabel: l10n.tasklistBulkMore,
          entries: [
            for (final b in overflow)
              TfMenuItem(
                label: b.label,
                icon: b.icon,
                destructive: b.destructive,
                onSelected: () => b.run(ctx),
              ),
            if (overflow.isNotEmpty) const TfMenuDivider(),
            ...selectEntries,
          ],
        ),
      ),
    );

    return Material(
      color: c.surface,
      elevation: 0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: compact ? BorderSide.none : BorderSide(color: c.borderDivider),
            bottom:
                compact ? BorderSide(color: c.borderDivider) : BorderSide.none,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TfSpacing.s3,
            vertical: TfSpacing.s2,
          ),
          child: Row(
            children: [
              TfIconButton(
                icon: TfIcons.close,
                semanticLabel: l10n.tasklistSelectionClear,
                onPressed: onClear,
              ),
              const SizedBox(width: TfSpacing.s2),
              if (compact) Expanded(child: title) else title,
              if (!compact) ...[
                const SizedBox(width: TfSpacing.s4),
                Expanded(
                  child: Wrap(
                    spacing: TfSpacing.s2,
                    runSpacing: TfSpacing.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final b in primary)
                        Builder(
                          builder: (ctx) => IntrinsicWidth(
                            child: b.destructive
                                ? TfButton.tertiary(
                                    label: b.label,
                                    onPressed: () => b.run(ctx),
                                  )
                                : TfButton.secondary(
                                    label: b.label,
                                    onPressed: () => b.run(ctx),
                                  ),
                          ),
                        ),
                      Builder(
                        builder: (ctx) => IntrinsicWidth(
                          child: TfButton.tertiary(
                            label: l10n.tasklistSelectMenu,
                            onPressed: () => showTfMenu(
                              ctx,
                              semanticLabel: l10n.tasklistSelectMenu,
                              entries: selectEntries,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                for (final b in primary)
                  Builder(
                    builder: (ctx) => TfIconButton(
                      icon: b.icon,
                      semanticLabel: b.label,
                      onPressed: () => b.run(ctx),
                    ),
                  ),
                overflowButton,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
