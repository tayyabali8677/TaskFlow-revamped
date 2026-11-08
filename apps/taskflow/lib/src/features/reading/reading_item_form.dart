/// The reading item form (O-29): a title, an optional link, minutes to read,
/// priority, notes and tags.
///
/// A link that does not look right is **kept as typed and flagged**, never
/// rejected (S-57): the person may paste something odd on purpose. A link that
/// only lacks `https://` offers to add it.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../tags/tags_providers.dart';
import '../tasks/task_pickers.dart';

/// Longest title.
const int readingTitleMaxLength = 200;

/// What the form returns.
typedef ReadingFormResult = ({
  String title,
  String? url,
  String? notes,
  Priority? priority,
  int? estMinutes,
  Set<String> tagIds,
});

/// Opens the form to add an item, or to edit [item] (with its [tagIds]).
/// Resolves null when cancelled.
Future<ReadingFormResult?> showReadingItemForm(
  BuildContext context, {
  ReadingItemRow? item,
  Set<String> tagIds = const {},
}) =>
    showTfDialog<ReadingFormResult>(
      context,
      builder: (ctx) => _ReadingForm(item: item, tagIds: tagIds),
    );

class _ReadingForm extends ConsumerStatefulWidget {
  const _ReadingForm({this.item, this.tagIds = const {}});

  final ReadingItemRow? item;
  final Set<String> tagIds;

  @override
  ConsumerState<_ReadingForm> createState() => _ReadingFormState();
}

class _ReadingFormState extends ConsumerState<_ReadingForm> {
  late final TextEditingController _title =
      TextEditingController(text: widget.item?.title ?? '');
  late final TextEditingController _url =
      TextEditingController(text: widget.item?.url ?? '');
  late final TextEditingController _minutes = TextEditingController(
    text: widget.item?.estMinutes?.toString() ?? '',
  );
  late final TextEditingController _notes =
      TextEditingController(text: widget.item?.notes ?? '');
  late Priority? _priority = widget.item?.priority;
  late Set<String> _tags = {...widget.tagIds};
  String? _titleError;
  String? _minutesError;

  @override
  void dispose() {
    _title.dispose();
    _url.dispose();
    _minutes.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = context.l10n;
    final title = _title.text.trim();
    final minutesText = _minutes.text.trim();
    final minutes = minutesText.isEmpty ? null : int.tryParse(minutesText);
    final titleError = title.isEmpty
        ? l10n.readingFormTitleRequired
        : title.length > readingTitleMaxLength
            ? l10n.readingFormTitleTooLong(readingTitleMaxLength)
            : null;
    final minutesError =
        minutesText.isNotEmpty && (minutes == null || minutes < 1)
            ? l10n.readingFormEstimateInvalid
            : null;
    if (titleError != null || minutesError != null) {
      setState(() {
        _titleError = titleError;
        _minutesError = minutesError;
      });
      return;
    }
    final url = _url.text.trim();
    final notes = _notes.text.trim();
    Navigator.of(context).pop((
      title: title,
      url: url.isEmpty ? null : url,
      notes: notes.isEmpty ? null : notes,
      priority: _priority,
      estMinutes: minutes,
      tagIds: _tags,
    ));
  }

  String? _urlWarning(AppLocalizations l10n) =>
      switch (UrlCheck.of(_url.text)) {
        UrlValidity.none || UrlValidity.valid => null,
        UrlValidity.missingScheme => l10n.readingUrlMissingScheme,
        UrlValidity.unsupportedScheme => l10n.readingUrlUnsupported,
        UrlValidity.invalid => l10n.readingUrlInvalid,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editing = widget.item != null;
    final allTags = ref.watch(tagsAllProvider).value ?? const <TagRow>[];
    final byId = {for (final t in allTags) t.id: t};
    final warning = _urlWarning(l10n);
    final missingScheme = UrlCheck.of(_url.text) == UrlValidity.missingScheme;
    return TfDialog(
      title: editing ? l10n.readingFormTitleEdit : l10n.readingFormTitleNew,
      maxWidth: 520,
      body: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TfFormField(
              label: l10n.readingFormTitle,
              errorText: _titleError,
              child: TfTextField(
                controller: _title,
                autofocus: true,
                semanticLabel: l10n.readingFormTitle,
                hasError: _titleError != null,
                textInputAction: TextInputAction.next,
                onChanged: (_) {
                  if (_titleError != null) setState(() => _titleError = null);
                },
              ),
            ),
            TfFormField(
              label: l10n.readingFormUrl,
              markerText: l10n.readingFormOptional,
              helpText: warning,
              child: TfTextField(
                controller: _url,
                semanticLabel: l10n.readingFormUrl,
                hintText: 'https://',
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (missingScheme)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TfButton.tertiary(
                  label: l10n.readingUrlFix,
                  onPressed: () => setState(() {
                    _url.text = UrlCheck.withScheme(_url.text) ?? _url.text;
                  }),
                ),
              ),
            TfFormField(
              label: l10n.readingFormEstimate,
              markerText: l10n.readingFormOptional,
              errorText: _minutesError,
              child: TfTextField(
                controller: _minutes,
                semanticLabel: l10n.readingFormEstimate,
                hasError: _minutesError != null,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                onChanged: (_) {
                  if (_minutesError != null) {
                    setState(() => _minutesError = null);
                  }
                },
              ),
            ),
            TfFormField(
              label: l10n.readingFormPriority,
              markerText: l10n.readingFormOptional,
              child: TfSelect<Priority?>(
                options: [
                  TfSelectOption(
                    value: null,
                    label: l10n.readingFormPriorityNone,
                  ),
                  for (final p in Priority.values)
                    TfSelectOption(value: p, label: priorityName(l10n, p)),
                ],
                value: _priority,
                hintText: l10n.readingFormPriorityNone,
                semanticLabel: l10n.readingFormPriority,
                sheetTitle: l10n.readingFormPriority,
                emptyMessage: l10n.readingFormPriorityNone,
                reserveErrorSpace: false,
                onChanged: (v) => setState(() => _priority = v),
              ),
            ),
            TfFormField(
              label: l10n.readingFormNotes,
              markerText: l10n.readingFormOptional,
              child: TfTextArea(
                controller: _notes,
                semanticLabel: l10n.readingFormNotes,
                reserveErrorSpace: false,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s2),
              child: Wrap(
                spacing: TfSpacing.s2,
                runSpacing: TfSpacing.s2,
                children: [
                  for (final id in _tags)
                    if (byId[id] case final t?)
                      TfChip.removable(
                        label: t.name,
                        color: TfPaletteColour.fromKey(t.colour)?.color,
                        removeLabel: l10n.neditRemoveTag(t.name),
                        onRemove: () =>
                            setState(() => _tags = {..._tags}..remove(id)),
                      ),
                  TfChip.add(
                    label: l10n.neditAddTag,
                    onAdd: () async {
                      final id = await pickTag(
                        context,
                        tags: [
                          for (final t in allTags)
                            if (!_tags.contains(t.id)) t,
                        ],
                        title: l10n.neditAddTag,
                      );
                      if (id != null && mounted) {
                        setState(() => _tags = {..._tags, id});
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TfButton.secondary(
          label: l10n.notesFormCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          label: editing ? l10n.notesFormSave : l10n.readingFormAdd,
          onPressed: _submit,
        ),
      ],
    );
  }
}
