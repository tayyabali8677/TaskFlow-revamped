/// The full-size receipt viewer: pinch or scroll to zoom a picture, arrow keys
/// or buttons for the next and previous receipt, a button to save a copy, and
/// Escape to close. A PDF or a format the app cannot draw says so and offers
/// the copy instead.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../tasks/form/form_labels.dart';
import 'receipts_model.dart';
import 'receipts_providers.dart';

/// Opens the viewer on [entries] at [index]. [titleOf] names an entry's
/// transaction; [onSaveCopy] saves its file.
Future<void> showReceiptViewer(
  BuildContext context, {
  required List<ReceiptEntry> entries,
  required int index,
  required String Function(ReceiptEntry entry) titleOf,
  required Future<void> Function(ReceiptEntry entry) onSaveCopy,
}) =>
    showTfDialog<void>(
      context,
      barrierDismissible: true,
      barrierLabel: context.l10n.commonClose,
      builder: (_) => _Viewer(
        entries: entries,
        start: index,
        titleOf: titleOf,
        onSaveCopy: onSaveCopy,
      ),
    );

class _Viewer extends ConsumerStatefulWidget {
  const _Viewer({
    required this.entries,
    required this.start,
    required this.titleOf,
    required this.onSaveCopy,
  });

  final List<ReceiptEntry> entries;
  final int start;
  final String Function(ReceiptEntry) titleOf;
  final Future<void> Function(ReceiptEntry) onSaveCopy;

  @override
  ConsumerState<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends ConsumerState<_Viewer> {
  late int _index = widget.start;
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _move(int by) {
    final next = _index + by;
    if (next < 0 || next >= widget.entries.length) return;
    setState(() => _index = next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final entry = widget.entries[_index];
    final file = entry.file;
    final title = widget.titleOf(entry);
    final content = ref.watch(
      receiptContentProvider((
        fileId: file.id,
        preview: canPreview(file.mimeType),
      )),
    );

    Widget body;
    final value = content.value;
    if (content.hasError ||
        value is ReceiptMissing ||
        value is ReceiptDamaged) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(TfSpacing.s5),
          child: Text(
            value is ReceiptDamaged ? l10n.frcptDamaged : l10n.frcptMissing,
            style: theme.textTheme.bodyLarge,
          ),
        ),
      );
    } else if (value is ReceiptPresent && value.bytes != null) {
      body = InteractiveViewer(
        key: ValueKey('viewer-${file.id}'),
        minScale: 1,
        maxScale: 6,
        child: Center(
          child: Image.memory(
            value.bytes!,
            fit: BoxFit.contain,
            semanticLabel: l10n.frcptViewerImage(title),
          ),
        ),
      );
    } else if (value is ReceiptPresent) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(TfSpacing.s5),
          child: Text(
            l10n.frcptViewerNoPreview,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
        ),
      );
    } else {
      body = TfSkeleton(
        semanticLabel: l10n.commonLoading,
        child: const Center(child: TfSkeletonBlock(width: 200, height: 160)),
      );
    }

    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
          _move(-1);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
          _move(1);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          Navigator.of(context).pop();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        namesRoute: true,
        label: l10n.frcptViewerTitle(title),
        child: Material(
          color: c.surface,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(TfSpacing.s4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            l10n.frcptViewerCounter(
                              _index + 1,
                              widget.entries.length,
                              dateText(context, entry.transaction.date),
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TfIconButton(
                      icon: TfIcons.close,
                      semanticLabel: l10n.commonClose,
                      tooltip: l10n.commonClose,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Expanded(child: ClipRect(child: body)),
              Padding(
                padding: const EdgeInsets.all(TfSpacing.s4),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: TfSpacing.s3,
                  runSpacing: TfSpacing.s3,
                  children: [
                    TfIconButton(
                      icon: TfIcons.previous,
                      semanticLabel: l10n.frcptViewerPrevious,
                      tooltip: l10n.frcptViewerPrevious,
                      onPressed: _index == 0 ? null : () => _move(-1),
                    ),
                    TfIconButton(
                      icon: TfIcons.next,
                      semanticLabel: l10n.frcptViewerNext,
                      tooltip: l10n.frcptViewerNext,
                      onPressed: _index == widget.entries.length - 1
                          ? null
                          : () => _move(1),
                    ),
                    TfButton.secondary(
                      label: l10n.frcptSaveCopy,
                      onPressed: () => widget.onSaveCopy(entry),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
