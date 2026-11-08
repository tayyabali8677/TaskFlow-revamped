/// The template editor (O-30): a name, an emoji, a description and the items,
/// each with the day it falls on (counted from the start date), a priority and
/// an estimate. A project template can hold milestones as well as tasks.
///
/// Nothing is written until Save; Save checks every row and says which one is
/// wrong. Built-in templates are never edited here: they are copied first.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../tasks/task_pickers.dart';

const int templateNameMaxLength = 80;
const int templateMaxItems = 60;

/// What the editor returns.
typedef TemplateEditorResult = ({
  String name,
  String? emoji,
  String? description,
  List<TemplateItemSpec> items,
});

/// Opens the editor for a new template of [kind], or for [template] with its
/// [items]. Resolves null when cancelled.
Future<TemplateEditorResult?> showTemplateEditor(
  BuildContext context, {
  required TemplateKind kind,
  TemplateRow? template,
  List<TemplateItemRow> items = const [],
}) =>
    showTfDialog<TemplateEditorResult>(
      context,
      builder: (ctx) => _Editor(kind: kind, template: template, items: items),
    );

class _Draft {
  _Draft({
    String title = '',
    int offset = 0,
    int? minutes,
    this.priority,
    this.kind = 'task',
  })  : title = TextEditingController(text: title),
        offset = TextEditingController(text: '$offset'),
        minutes = TextEditingController(text: minutes?.toString() ?? '');

  final TextEditingController title;
  final TextEditingController offset;
  final TextEditingController minutes;
  Priority? priority;
  String kind;
  String? error;

  void dispose() {
    title.dispose();
    offset.dispose();
    minutes.dispose();
  }
}

class _Editor extends StatefulWidget {
  const _Editor({required this.kind, this.template, this.items = const []});

  final TemplateKind kind;
  final TemplateRow? template;
  final List<TemplateItemRow> items;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final TextEditingController _name =
      TextEditingController(text: widget.template?.name ?? '');
  late final TextEditingController _emoji =
      TextEditingController(text: widget.template?.emoji ?? '');
  late final TextEditingController _description =
      TextEditingController(text: widget.template?.description ?? '');
  late final List<_Draft> _drafts = [
    for (final i in widget.items)
      _Draft(
        title: i.title,
        offset: i.dayOffset,
        minutes: i.estimateMinutes,
        priority: i.priority,
        kind: i.itemKind,
      ),
  ];
  String? _nameError;
  String? _itemsError;

  @override
  void initState() {
    super.initState();
    if (_drafts.isEmpty) _drafts.add(_Draft());
  }

  @override
  void dispose() {
    _name.dispose();
    _emoji.dispose();
    _description.dispose();
    for (final d in _drafts) {
      d.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final l10n = context.l10n;
    final name = _name.text.trim();
    final nameError = name.isEmpty
        ? l10n.templatesEditorNameRequired
        : name.length > templateNameMaxLength
            ? l10n.templatesEditorNameTooLong(templateNameMaxLength)
            : null;
    final specs = <TemplateItemSpec>[];
    var bad = false;
    for (final d in _drafts) {
      d.error = null;
      final title = d.title.text.trim();
      final offset = int.tryParse(d.offset.text.trim());
      final minutesText = d.minutes.text.trim();
      final minutes = minutesText.isEmpty ? null : int.tryParse(minutesText);
      if (title.isEmpty) {
        d.error = l10n.templatesEditorItemTitleRequired;
      } else if (offset == null || offset < 0) {
        d.error = l10n.templatesEditorDayInvalid;
      } else if (minutesText.isNotEmpty && (minutes == null || minutes < 0)) {
        d.error = l10n.templatesEditorEstimateInvalid;
      }
      if (d.error != null) {
        bad = true;
        continue;
      }
      specs.add(TemplateItemSpec(
        title: title,
        kind: d.kind,
        dayOffset: offset!,
        priority: d.priority,
        estimateMinutes: minutes,
      ));
    }
    final itemsError = _drafts.isEmpty ? l10n.templatesEditorNeedItem : null;
    if (nameError != null || bad || itemsError != null) {
      setState(() {
        _nameError = nameError;
        _itemsError = itemsError;
      });
      return;
    }
    final emoji = _emoji.text.trim();
    final description = _description.text.trim();
    Navigator.of(context).pop((
      name: name,
      emoji: emoji.isEmpty ? null : emoji,
      description: description.isEmpty ? null : description,
      items: specs,
    ));
  }

  void _move(int index, int delta) {
    final to = index + delta;
    if (to < 0 || to >= _drafts.length) return;
    setState(() {
      final d = _drafts.removeAt(index);
      _drafts.insert(to, d);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editing = widget.template != null;
    final project = widget.kind == TemplateKind.project;
    return TfDialog(
      title: editing
          ? l10n.templatesEditorTitleEdit
          : project
              ? l10n.templatesEditorTitleNewProject
              : l10n.templatesEditorTitleNewTask,
      maxWidth: 640,
      body: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TfFormField(
                label: l10n.templatesEditorName,
                errorText: _nameError,
                child: TfTextField(
                  controller: _name,
                  autofocus: true,
                  semanticLabel: l10n.templatesEditorName,
                  hasError: _nameError != null,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                ),
              ),
              TfFormField(
                label: l10n.templatesEditorEmoji,
                markerText: l10n.templatesOptional,
                child: TfTextField(
                  controller: _emoji,
                  semanticLabel: l10n.templatesEditorEmoji,
                  textInputAction: TextInputAction.next,
                ),
              ),
              TfFormField(
                label: l10n.templatesEditorDescription,
                markerText: l10n.templatesOptional,
                child: TfTextArea(
                  controller: _description,
                  semanticLabel: l10n.templatesEditorDescription,
                  reserveErrorSpace: false,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: TfSpacing.s3),
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.templatesEditorItems,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ),
              if (_itemsError != null)
                Text(
                  _itemsError!,
                  style: TextStyle(color: TfColorSet.of(context).dangerText),
                ),
              for (final (i, d) in _drafts.indexed)
                _ItemEditor(
                  key: ObjectKey(d),
                  index: i,
                  draft: d,
                  project: project,
                  count: _drafts.length,
                  onChanged: () => setState(() => d.error = null),
                  onMoveUp: () => _move(i, -1),
                  onMoveDown: () => _move(i, 1),
                  onRemove: () => setState(() {
                    _drafts.removeAt(i).dispose();
                  }),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TfButton.secondary(
                  label: l10n.templatesEditorAddTask,
                  onPressed: _drafts.length >= templateMaxItems
                      ? null
                      : () => setState(() => _drafts.add(_Draft())),
                ),
              ),
              if (project)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TfButton.tertiary(
                    label: l10n.templatesEditorAddMilestone,
                    onPressed: _drafts.length >= templateMaxItems
                        ? null
                        : () => setState(
                              () => _drafts.add(_Draft(kind: 'milestone')),
                            ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TfButton.secondary(
          label: l10n.notesFormCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          label: l10n.notesFormSave,
          onPressed: _submit,
        ),
      ],
    );
  }
}

class _ItemEditor extends StatelessWidget {
  const _ItemEditor({
    super.key,
    required this.index,
    required this.draft,
    required this.project,
    required this.count,
    required this.onChanged,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onRemove,
  });

  final int index;
  final _Draft draft;
  final bool project;
  final int count;
  final VoidCallback onChanged;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final milestone = draft.kind == 'milestone';
    final n = index + 1;
    return Container(
      margin: const EdgeInsets.only(top: TfSpacing.s3),
      padding: const EdgeInsets.all(TfSpacing.s3),
      decoration: BoxDecoration(
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfTextField(
            controller: draft.title,
            semanticLabel: milestone
                ? l10n.templatesEditorMilestoneTitle(n)
                : l10n.templatesEditorItemTitle(n),
            hintText: milestone
                ? l10n.templatesEditorMilestoneHint
                : l10n.templatesEditorItemHint,
            hasError: draft.error != null,
            reserveErrorSpace: false,
            onChanged: (_) => onChanged(),
          ),
          const SizedBox(height: TfSpacing.s2),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 110,
                child: TfTextField(
                  controller: draft.offset,
                  semanticLabel: l10n.templatesEditorDay(n),
                  hintText: l10n.templatesEditorDayHint,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  reserveErrorSpace: false,
                  onChanged: (_) => onChanged(),
                ),
              ),
              if (!milestone) ...[
                SizedBox(
                  width: 150,
                  child: TfSelect<Priority?>(
                    options: [
                      TfSelectOption(
                        value: null,
                        label: l10n.templatesEditorPriorityNone,
                      ),
                      for (final p in Priority.values)
                        TfSelectOption(value: p, label: priorityName(l10n, p)),
                    ],
                    value: draft.priority,
                    hintText: l10n.templatesEditorPriorityNone,
                    semanticLabel: l10n.templatesEditorPriority(n),
                    sheetTitle: l10n.templatesEditorPriority(n),
                    emptyMessage: l10n.templatesEditorPriorityNone,
                    reserveErrorSpace: false,
                    onChanged: (v) {
                      draft.priority = v;
                      onChanged();
                    },
                  ),
                ),
                SizedBox(
                  width: 120,
                  child: TfTextField(
                    controller: draft.minutes,
                    semanticLabel: l10n.templatesEditorEstimate(n),
                    hintText: l10n.templatesEditorEstimateHint,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    reserveErrorSpace: false,
                    onChanged: (_) => onChanged(),
                  ),
                ),
              ],
              TfIconButton(
                icon: Icons.arrow_upward,
                semanticLabel: l10n.templatesEditorMoveUp(n),
                onPressed: index == 0 ? null : onMoveUp,
              ),
              TfIconButton(
                icon: Icons.arrow_downward,
                semanticLabel: l10n.templatesEditorMoveDown(n),
                onPressed: index == count - 1 ? null : onMoveDown,
              ),
              TfIconButton(
                icon: TfIcons.delete,
                semanticLabel: l10n.templatesEditorRemove(n),
                onPressed: onRemove,
              ),
            ],
          ),
          if (draft.error != null)
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s2),
              child: Text(
                draft.error!,
                style: TextStyle(color: c.dangerText),
              ),
            ),
        ],
      ),
    );
  }
}
