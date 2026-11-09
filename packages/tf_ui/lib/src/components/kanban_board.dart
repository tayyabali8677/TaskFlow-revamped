/// Kanban board, C-28.
///
/// Columns with a title and a count, cards the caller draws, drag between and
/// within columns, drop-target and empty states, and a horizontal snap scroll
/// below 600px where one column is nearly full width.
///
/// Data in, callbacks out: the board holds no task data and writes nothing.
/// A drop is reported as `onCardMoved(cardId, toColumnId, index)` where
/// `index` is the insertion position in the target column's cards as they are
/// now, before the dragged card is removed (dropped on the card at index 2:
/// 2; dropped below the last card: the card count). The caller applies it or, if the write
/// fails, simply does not change the data and the card is back where it was.
///
/// Touch and keyboard alternatives to dragging: on a focused card, Alt plus
/// Left or Right moves it to the neighbouring column (end of that column),
/// Alt plus Up or Down moves it within its column, and screen readers get the
/// same four as custom actions. The caller can add a "Move to column" menu
/// item to its card for touch.
///
/// The board needs a bounded height (put it in an `Expanded`).
library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart'
    show HardwareKeyboard, KeyDownEvent, KeyEvent, LogicalKeyboardKey;

import '../foundation/density_scope.dart';
import '../foundation/interactive.dart';
import '../tokens/colors.dart';
import '../tokens/metrics.dart';

@immutable
final class TfKanbanCard {
  const TfKanbanCard({
    required this.id,
    required this.child,
    required this.semanticLabel,
    this.draggable = true,
  });

  final String id;

  /// The card face (typically a compact task card).
  final Widget child;
  final String semanticLabel;
  final bool draggable;
}

@immutable
final class TfKanbanColumn {
  const TfKanbanColumn({
    required this.id,
    required this.title,
    required this.countText,
    required this.cards,
    required this.emptyText,
    this.footer,
    this.color,
  });

  final String id;
  final String title;

  /// "4", or "4 of 10" when filtered.
  final String countText;
  final List<TfKanbanCard> cards;

  /// Shown when the column has no cards ("Nothing here yet").
  final String emptyText;

  /// Inline-add control at the foot of the column.
  final Widget? footer;

  /// The status colour of the column's marker.
  final Color? color;
}

@immutable
final class TfKanbanLabels {
  const TfKanbanLabels({
    required this.boardLabel,
    required this.moveToPreviousColumn,
    required this.moveToNextColumn,
    required this.moveUp,
    required this.moveDown,
    required this.dropHere,
  });

  final String boardLabel;
  final String moveToPreviousColumn;
  final String moveToNextColumn;
  final String moveUp;
  final String moveDown;

  /// Spoken name of the drop target while dragging.
  final String dropHere;
}

final class TfKanbanBoard extends StatelessWidget {
  const TfKanbanBoard({
    required this.columns,
    required this.labels,
    required this.onCardMoved,
    this.columnWidth = 288,
    this.snapBelow = 600,
    super.key,
  });

  final List<TfKanbanColumn> columns;
  final TfKanbanLabels labels;
  final void Function(String cardId, String toColumnId, int index) onCardMoved;
  final double columnWidth;

  /// Below this width the columns snap, one at a time.
  final double snapBelow;

  @override
  Widget build(BuildContext context) {
    // Tab goes column by column, each from its first card to its footer. The
    // cards are built lazily after layout, so tree order would visit every
    // column's footer (built at once) before any card; naming the order makes
    // it independent of build timing (P3-T18).
    return Semantics(
      container: true,
      label: labels.boardLabel,
      child: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: LayoutBuilder(
          builder: (context, box) {
            Widget col(int i) => FocusTraversalOrder(
                  order: NumericFocusOrder(i.toDouble()),
                  child: FocusTraversalGroup(
                    policy: ReadingOrderTraversalPolicy(),
                    child: _Column(
                      column: columns[i],
                      index: i,
                      columns: columns,
                      labels: labels,
                      onCardMoved: onCardMoved,
                    ),
                  ),
                );
            if (box.maxWidth < snapBelow) {
              return PageView.builder(
                padEnds: false,
                controller: PageController(viewportFraction: 0.88),
                itemCount: columns.length,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsetsDirectional.only(end: TfSpacing.s3),
                  child: col(i),
                ),
              );
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < columns.length; i++)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: TfSpacing.s3,
                      ),
                      child: SizedBox(width: columnWidth, child: col(i)),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

final class _Column extends StatelessWidget {
  const _Column({
    required this.column,
    required this.index,
    required this.columns,
    required this.labels,
    required this.onCardMoved,
  });

  final TfKanbanColumn column;
  final int index;
  final List<TfKanbanColumn> columns;
  final TfKanbanLabels labels;
  final void Function(String, String, int) onCardMoved;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context).textTheme;
    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (d) =>
          onCardMoved(d.data, column.id, column.cards.length),
      builder: (context, candidates, _) => DecoratedBox(
        decoration: BoxDecoration(
          color: c.surfaceSubtle,
          borderRadius: BorderRadius.circular(TfRadius.lg),
          border: Border.all(
            color: candidates.isNotEmpty ? c.primary : c.borderDivider,
            width: candidates.isNotEmpty ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(TfSpacing.s4),
              child: Semantics(
                header: true,
                container: true,
                label: '${column.title}, ${column.countText}',
                excludeSemantics: true,
                child: Row(
                  children: [
                    if (column.color != null) ...[
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: column.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: TfSpacing.s3),
                    ],
                    Expanded(
                      child: Text(
                        column.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.labelLarge,
                      ),
                    ),
                    const SizedBox(width: TfSpacing.s3),
                    Text(
                      column.countText,
                      maxLines: 1,
                      style: theme.bodySmall!.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: column.cards.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(TfSpacing.s4),
                      child: Text(
                        column.emptyText,
                        textAlign: TextAlign.center,
                        style: theme.bodySmall,
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: TfSpacing.s3,
                      ),
                      itemCount: column.cards.length,
                      itemBuilder: (context, i) => _CardSlot(
                        card: column.cards[i],
                        column: column,
                        columnIndex: index,
                        cardIndex: i,
                        columns: columns,
                        labels: labels,
                        onCardMoved: onCardMoved,
                      ),
                    ),
            ),
            if (column.footer != null)
              Padding(
                padding: const EdgeInsets.all(TfSpacing.s3),
                child: column.footer,
              ),
          ],
        ),
      ),
    );
  }
}

final class _CardSlot extends StatelessWidget {
  const _CardSlot({
    required this.card,
    required this.column,
    required this.columnIndex,
    required this.cardIndex,
    required this.columns,
    required this.labels,
    required this.onCardMoved,
  });

  final TfKanbanCard card;
  final TfKanbanColumn column;
  final int columnIndex;
  final int cardIndex;
  final List<TfKanbanColumn> columns;
  final TfKanbanLabels labels;
  final void Function(String, String, int) onCardMoved;

  void _toColumn(int target) {
    if (target < 0 || target >= columns.length) return;
    onCardMoved(card.id, columns[target].id, columns[target].cards.length);
  }

  void _within(int delta) {
    final to = cardIndex + delta;
    if (to < 0 || to >= column.cards.length) return;
    // Indexes are in the current list: after the next card is to + 1.
    onCardMoved(card.id, column.id, delta > 0 ? to + 1 : to);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || !card.draggable) {
      return KeyEventResult.ignored;
    }
    if (!HardwareKeyboard.instance.isAltPressed) return KeyEventResult.ignored;
    final rtl = Directionality.of(node.context!) == TextDirection.rtl;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _toColumn(columnIndex + (rtl ? 1 : -1));
    } else if (key == LogicalKeyboardKey.arrowRight) {
      _toColumn(columnIndex + (rtl ? -1 : 1));
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _within(-1);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      _within(1);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final touch = tfIsTouchPlatform(context);

    Widget face = _FocusFrame(
      onKey: _onKey,
      child: Semantics(
        container: true,
        label: card.semanticLabel,
        customSemanticsActions: card.draggable
            ? {
                if (columnIndex > 0)
                  CustomSemanticsAction(label: labels.moveToPreviousColumn):
                      () => _toColumn(columnIndex - 1),
                if (columnIndex < columns.length - 1)
                  CustomSemanticsAction(label: labels.moveToNextColumn): () =>
                      _toColumn(columnIndex + 1),
                if (cardIndex > 0)
                  CustomSemanticsAction(label: labels.moveUp): () =>
                      _within(-1),
                if (cardIndex < column.cards.length - 1)
                  CustomSemanticsAction(label: labels.moveDown): () =>
                      _within(1),
              }
            : const {},
        child: card.child,
      ),
    );

    if (card.draggable) {
      final feedback = Material(
        color: Colors.transparent,
        elevation: 4,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: card.child,
        ),
      );
      final childWhenDragging = Opacity(opacity: 0.4, child: face);
      face = touch
          ? LongPressDraggable<String>(
              data: card.id,
              feedback: feedback,
              childWhenDragging: childWhenDragging,
              child: face,
            )
          : Draggable<String>(
              data: card.id,
              feedback: feedback,
              childWhenDragging: childWhenDragging,
              child: face,
            );
    }

    return DragTarget<String>(
      onWillAcceptWithDetails: (d) => d.data != card.id,
      onAcceptWithDetails: (d) {
        // Dropping onto a card puts the dragged card before it. The index is
        // in the column as it is now, before the dragged card is removed.
        onCardMoved(d.data, column.id, cardIndex);
      },
      builder: (context, candidates, _) => Padding(
        padding: const EdgeInsets.only(bottom: TfSpacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (candidates.isNotEmpty)
              Container(
                height: 3,
                margin: const EdgeInsets.only(bottom: TfSpacing.s2),
                decoration: BoxDecoration(
                  color: c.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            face,
          ],
        ),
      ),
    );
  }
}

/// A focus scope for a card so the arrow-key moves work and the focused card
/// shows the shared ring.
final class _FocusFrame extends StatefulWidget {
  const _FocusFrame({required this.child, required this.onKey});

  final Widget child;
  final KeyEventResult Function(FocusNode node, KeyEvent event) onKey;

  @override
  State<_FocusFrame> createState() => _FocusFrameState();
}

final class _FocusFrameState extends State<_FocusFrame> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Focus(
      onKeyEvent: widget.onKey,
      onFocusChange: (f) => setState(() => _focused = f),
      // The card face usually holds focusable controls of its own; the frame
      // takes the ring when focus is anywhere inside it.
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(TfRadius.md),
          boxShadow: tfFocusRing(c, focused: _focused),
        ),
        child: widget.child,
      ),
    );
  }
}
