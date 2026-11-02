/// The two small overlays of the calendar: the "new task here" dialog that
/// follows dragging over empty space, and the block editor (O-47, a sheet on
/// Android) that stands in for dragging a block's edge.
///
/// Both only collect input and return it. The caller performs the write
/// after the overlay has closed, so the Undo toast outlives the overlay.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../tasks/form/form_labels.dart';
import 'calendar_labels.dart';
import 'calendar_model.dart';

/// Asks for the title of a task that will occupy [startMinute]..[endMinute]
/// on [date]. Resolves with the trimmed title, or null when cancelled.
Future<String?> showBlockCreateDialog(
  BuildContext context, {
  required LocalDate date,
  required int startMinute,
  required int endMinute,
}) {
  final l10n = context.l10n;
  return showTfDialog<String>(
    context,
    barrierLabel: l10n.calCreateCancel,
    builder: (ctx) => TfDismissOnEscape(
      child: _CreateDialog(
        date: date,
        startMinute: startMinute,
        endMinute: endMinute,
      ),
    ),
  );
}

class _CreateDialog extends StatefulWidget {
  const _CreateDialog({
    required this.date,
    required this.startMinute,
    required this.endMinute,
  });

  final LocalDate date;
  final int startMinute;
  final int endMinute;

  @override
  State<_CreateDialog> createState() => _CreateDialogState();
}

class _CreateDialogState extends State<_CreateDialog> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _title => _controller.text.trim();

  void _submit() {
    if (_title.isEmpty) return;
    Navigator.of(context).pop(_title);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfDialog(
      title: l10n.calCreateTitle,
      message: l10n.calCreateWhen(
        dateTimeOf(widget.date),
        rangeText(l10n, widget.startMinute, widget.endMinute),
      ),
      body: TfTextField(
        controller: _controller,
        autofocus: true,
        hintText: l10n.calCreateHint,
        semanticLabel: l10n.calCreateLabel,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        reserveErrorSpace: false,
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.calCreateCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          label: l10n.calCreateAdd,
          onPressed: _title.isEmpty ? null : _submit,
          disabledReason: _title.isEmpty ? l10n.calCreateNeedsTitle : null,
        ),
      ],
    );
  }
}

/// What the block editor asks for.
sealed class BlockEdit {
  const BlockEdit();
}

/// Set a new start and length.
final class BlockEditSave extends BlockEdit {
  const BlockEditSave({required this.startMinute, required this.minutes});

  final int startMinute;
  final int minutes;
}

final class BlockEditOpen extends BlockEdit {
  const BlockEditOpen();
}

final class BlockEditComplete extends BlockEdit {
  const BlockEditComplete({required this.completed});

  final bool completed;
}

final class BlockEditUnschedule extends BlockEdit {
  const BlockEditUnschedule();
}

/// Opens the editor for [item] (a task block) in a bottom sheet.
/// [unscheduleLabel] words the button that takes the block off the grid ("Take
/// off calendar" on the calendar, "Back to the list" on the daily plan).
Future<BlockEdit?> showBlockEditor(
  BuildContext context,
  CalendarItem item, {
  String? unscheduleLabel,
}) {
  final l10n = context.l10n;
  return showTfSheet<BlockEdit>(
    context,
    title: item.title,
    dismissLabel: l10n.commonClose,
    builder: (ctx) =>
        _BlockEditor(item: item, unscheduleLabel: unscheduleLabel),
  );
}

class _BlockEditor extends StatefulWidget {
  const _BlockEditor({required this.item, this.unscheduleLabel});

  final CalendarItem item;
  final String? unscheduleLabel;

  @override
  State<_BlockEditor> createState() => _BlockEditorState();
}

class _BlockEditorState extends State<_BlockEditor> {
  late int? _start = widget.item.startMinute;
  late int? _minutes = widget.item.durationMinutes;

  bool get _valid =>
      _start != null &&
      _minutes != null &&
      _minutes! >= 1 &&
      _start! + _minutes! <= minutesPerDay;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = widget.item;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        TfSpacing.s5,
        TfSpacing.s2,
        TfSpacing.s5,
        TfSpacing.s5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          TfFormField(
            label: l10n.calEditorStart,
            reserveErrorSpace: false,
            child: TfTimeField(
              key: const ValueKey('block-start'),
              value: _start,
              onChanged: (v) => setState(() => _start = v),
              labels: timePickerLabels(context),
              semanticLabel: l10n.calEditorStart,
              stepMinutes: 15,
              reserveErrorSpace: false,
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          TfFormField(
            label: l10n.calEditorLength,
            reserveErrorSpace: false,
            child: TfDurationField(
              key: const ValueKey('block-length'),
              value: _minutes,
              onChanged: (v) => setState(() => _minutes = v),
              invalidMessage: l10n.calEditorLengthInvalid,
              semanticLabel: l10n.calEditorLength,
              reserveErrorSpace: false,
            ),
          ),
          const SizedBox(height: TfSpacing.s5),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              TfButton.primary(
                label: l10n.calEditorSave,
                onPressed: _valid
                    ? () => Navigator.of(context).pop(
                          BlockEditSave(
                            startMinute: _start!,
                            minutes: _minutes!,
                          ),
                        )
                    : null,
                disabledReason: _valid ? null : l10n.calEditorInvalid,
              ),
              TfButton.secondary(
                label: l10n.calEditorOpen,
                onPressed: () =>
                    Navigator.of(context).pop(const BlockEditOpen()),
              ),
              TfButton.secondary(
                label: item.completed
                    ? l10n.calEditorReopen
                    : l10n.calEditorComplete,
                onPressed: () => Navigator.of(context)
                    .pop(BlockEditComplete(completed: !item.completed)),
              ),
              TfButton.tertiary(
                label: widget.unscheduleLabel ?? l10n.calEditorUnschedule,
                onPressed: () =>
                    Navigator.of(context).pop(const BlockEditUnschedule()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
