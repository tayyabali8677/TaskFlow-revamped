/// Custom fields (S-89): create, rename, reorder and delete the fields tasks
/// can carry. Desktop renames inline; a phone opens the editor. Deleting says
/// how many values go with the field and offers a guarded Undo.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/p7_providers.dart';
import '../../l10n/l10n.dart';
import '../projects/undo_toaster.dart';
import '../settings/settings_page.dart';
import 'custom_fields_providers.dart';
import 'field_editor_dialog.dart';

/// Longest field name accepted.
const int customFieldNameMax = 60;

String kindLabel(AppLocalizations l10n, CustomFieldKind? kind) =>
    switch (kind) {
      CustomFieldKind.text => l10n.cfieldTypeText,
      CustomFieldKind.number => l10n.cfieldTypeNumber,
      CustomFieldKind.url => l10n.cfieldTypeUrl,
      CustomFieldKind.checkbox => l10n.cfieldTypeCheckbox,
      CustomFieldKind.select => l10n.cfieldTypeSelect,
      CustomFieldKind.rating => l10n.cfieldTypeRating,
      CustomFieldKind.date => l10n.cfieldTypeDate,
      CustomFieldKind.worldClock => l10n.cfieldTypeWorldClock,
      CustomFieldKind.location => l10n.cfieldTypeLocation,
      CustomFieldKind.button => l10n.cfieldTypeButton,
      null => l10n.cfieldTypeUnknown,
    };

class CustomFieldsScreen extends ConsumerWidget {
  const CustomFieldsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fields = ref.watch(customFieldViewsProvider);
    return SettingsPage(
      listKey: const ValueKey('custom-fields-list'),
      title: l10n.cfieldTitle,
      backLabel: l10n.cfieldBack,
      children: [
        ErrorBoundary<List<FieldView>>(
          value: fields,
          level: ErrorBoundaryLevel.component,
          reportAs: 'CustomFieldsScreen',
          onRetry: () => ref.invalidate(customFieldViewsProvider),
          loading: (_) => TfSkeletonList(
            semanticLabel: l10n.commonLoading,
            rows: 3,
          ),
          data: (context, list) => _Body(fields: list),
        ),
      ],
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.fields});

  final List<FieldView> fields;

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    await showFieldEditor(context, existing: fields);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (fields.isEmpty) {
      return TfEmptyState.firstUse(
        title: l10n.cfieldEmptyTitle,
        message: l10n.cfieldEmptyBody,
        actionLabel: l10n.cfieldNew,
        onAction: () => _create(context, ref),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.cfieldIntro, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: TfSpacing.s4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfButton.primary(
              key: const ValueKey('cfield-new'),
              label: l10n.cfieldNew,
              onPressed: () => _create(context, ref),
            ),
          ),
        ),
        const SizedBox(height: TfSpacing.s4),
        for (final (i, f) in fields.indexed)
          _FieldRow(
            key: ValueKey('cfield-row-${f.id}'),
            field: f,
            all: fields,
            canUp: i > 0,
            canDown: i < fields.length - 1,
          ),
      ],
    );
  }
}

class _FieldRow extends ConsumerStatefulWidget {
  const _FieldRow({
    super.key,
    required this.field,
    required this.all,
    required this.canUp,
    required this.canDown,
  });

  final FieldView field;
  final List<FieldView> all;
  final bool canUp;
  final bool canDown;

  @override
  ConsumerState<_FieldRow> createState() => _FieldRowState();
}

class _FieldRowState extends ConsumerState<_FieldRow> {
  late final TextEditingController _name =
      TextEditingController(text: widget.field.name);
  final FocusNode _focus = FocusNode();
  String? _error;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commitName();
    });
  }

  @override
  void didUpdateWidget(_FieldRow old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && _name.text != widget.field.name) {
      _name.text = widget.field.name;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _commitName() async {
    final l10n = context.l10n;
    final text = _name.text.trim();
    if (text == widget.field.name) {
      if (_error != null) setState(() => _error = null);
      return;
    }
    final problem = validateFieldName(
      l10n,
      text,
      widget.all,
      exceptId: widget.field.id,
    );
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() => _error = null);
    final repo = ref.read(customFieldRepositoryProvider);
    final ok = await runWrite(
      context,
      ref,
      where: 'cfield.rename',
      revert: () => _name.text = widget.field.name,
      write: () async {
        await repo.updateField(widget.field.id, name: Value(text));
      },
    );
    if (!ok && mounted) _name.text = widget.field.name;
  }

  Future<void> _move(int delta) async {
    final ids = [for (final f in widget.all) f.id];
    final i = ids.indexOf(widget.field.id);
    final j = i + delta;
    if (i < 0 || j < 0 || j >= ids.length) return;
    ids.insert(j, ids.removeAt(i));
    final repo = ref.read(customFieldRepositoryProvider);
    await runWrite(
      context,
      ref,
      where: 'cfield.reorder',
      write: () => repo.reorderFields(ids),
    );
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final repo = ref.read(customFieldRepositoryProvider);
    final toaster = UndoToaster(context, ref);
    final field = widget.field;
    final SubtreeCounts counts;
    try {
      counts = await repo.deleteFieldCounts(field.id);
    } on Object {
      return;
    }
    if (!mounted) return;
    final values = counts.byTable['custom_field_values'] ?? 0;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.cfieldDeleteTitle(field.name),
      message: l10n.cfieldDeleteMessage,
      confirmLabel: l10n.cfieldDeleteConfirm,
      cancelLabel: l10n.cfieldCancel,
      consequences: [
        TfConsequence(label: l10n.cfieldDeleteValues, count: '$values'),
      ],
    );
    if (!confirmed || !mounted) return;
    SubtreeCounts? done;
    final ok = await runWrite(
      context,
      ref,
      where: 'cfield.delete',
      write: () async => done = await repo.deleteField(field.id),
    );
    if (!ok) return;
    final hlc = done!.deleteHlc!;
    toaster.show(
      message: l10n.cfieldDeleted(field.name),
      debugLabel: 'cfield.delete',
      undo: () async {
        try {
          await repo.restoreField(field.id, expectedHlc: hlc);
        } on Object {
          throw const UndoRefused();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = widget.field;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final inline = !tfIsTouchPlatform(context);
    final summary = [
      kindLabel(l10n, f.kind),
      l10n.cfieldUsage(f.usage),
      if (f.kind == CustomFieldKind.select && f.options.isNotEmpty)
        f.options.join(', '),
    ].join(' · ');
    final nameWidget = inline
        ? TfTextField(
            controller: _name,
            focusNode: _focus,
            semanticLabel: l10n.cfieldNameLabel,
            errorText: _error,
            reserveErrorSpace: false,
            onSubmitted: (_) => _commitName(),
          )
        : Text(f.name, style: theme.textTheme.bodyLarge);
    return Container(
      margin: const EdgeInsets.only(bottom: TfSpacing.s3),
      padding: const EdgeInsets.all(TfSpacing.s3),
      decoration: BoxDecoration(
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          nameWidget,
          const SizedBox(height: TfSpacing.s1),
          Text(
            summary,
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: TfSpacing.s2),
          Wrap(
            spacing: TfSpacing.s1,
            children: [
              TfIconButton(
                icon: TfIcons.edit,
                semanticLabel: l10n.cfieldEditField(f.name),
                onPressed: () =>
                    showFieldEditor(context, existing: widget.all, field: f),
              ),
              TfIconButton(
                icon: TfIcons.moveUp,
                semanticLabel: l10n.cfieldMoveUp(f.name),
                onPressed: widget.canUp ? () => _move(-1) : null,
              ),
              TfIconButton(
                icon: TfIcons.moveDown,
                semanticLabel: l10n.cfieldMoveDown(f.name),
                onPressed: widget.canDown ? () => _move(1) : null,
              ),
              TfIconButton(
                icon: TfIcons.delete,
                semanticLabel: l10n.cfieldDeleteField(f.name),
                onPressed: _delete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Why [name] is not acceptable, or null.
String? validateFieldName(
  AppLocalizations l10n,
  String name,
  List<FieldView> all, {
  String? exceptId,
}) {
  final t = name.trim();
  if (t.isEmpty) return l10n.cfieldErrorNameRequired;
  if (t.length > customFieldNameMax) {
    return l10n.cfieldErrorNameTooLong(customFieldNameMax);
  }
  final lower = t.toLowerCase();
  for (final f in all) {
    if (f.id != exceptId && f.name.trim().toLowerCase() == lower) {
      return l10n.cfieldErrorNameTaken(f.name);
    }
  }
  return null;
}
