/// Templates: task templates (S-16) and project templates (S-34) on one screen
/// with a switch. Built-in templates come first and are always present, so
/// only "your templates" can be empty. Each card previews its items before it
/// is used. The built-in part and the custom part load on their own: if the
/// built-ins cannot be written the custom ones still show.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../tasks/task_pickers.dart';
import 'templates_actions.dart';
import 'templates_providers.dart';

class TemplatesScreen extends ConsumerStatefulWidget {
  const TemplatesScreen({super.key, this.link});

  final TemplatesRoute? link;

  @override
  ConsumerState<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends ConsumerState<TemplatesScreen> {
  late final TemplatesActions _actions = TemplatesActions(context, ref);

  @override
  void initState() {
    super.initState();
    final kind = widget.link?.kind;
    if (kind != null) {
      Future.microtask(() {
        if (mounted) ref.read(templateKindProvider.notifier).select(kind);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final kind = ref.watch(templateKindProvider);
    final builtIn = ref.watch(builtInTemplatesProvider);
    final list = ref.watch(templatesProvider(kind));
    return LayoutBuilder(
      builder: (context, box) {
        final gutter = box.maxWidth < 600 ? TfSpacing.s5 : TfSpacing.s6;
        return Padding(
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, 0),
          child: ListView(
            key: const ValueKey('templates-list'),
            padding: const EdgeInsets.only(bottom: TfSpacing.s8),
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: TfSpacing.s4,
                runSpacing: TfSpacing.s3,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.templatesTitle,
                      style: theme.textTheme.headlineLarge,
                    ),
                  ),
                  TfButton.primary(
                    label: kind == TemplateKind.project
                        ? l10n.templatesNewProject
                        : l10n.templatesNewTask,
                    onPressed: () => _actions.create(kind),
                  ),
                ],
              ),
              const SizedBox(height: TfSpacing.s4),
              TfSegmentedControl<TemplateKind>(
                semanticLabel: l10n.templatesKindLabel,
                segments: [
                  TfSegment(
                    value: TemplateKind.task,
                    label: l10n.templatesKindTask,
                  ),
                  TfSegment(
                    value: TemplateKind.project,
                    label: l10n.templatesKindProject,
                  ),
                ],
                value: kind,
                onChanged: ref.read(templateKindProvider.notifier).select,
              ),
              ...list.when(
                skipLoadingOnReload: true,
                loading: () => [
                  const SizedBox(height: TfSpacing.s4),
                  TfSkeletonList(
                    key: const ValueKey('templates-loading'),
                    semanticLabel: l10n.commonLoading,
                    rows: 3,
                    twoLines: true,
                  ),
                ],
                error: (e, _) => [
                  TfErrorState.component(
                    key: const ValueKey('templates-error'),
                    title: l10n.templatesLoadErrorTitle,
                    message: l10n.templatesLoadError,
                    retryLabel: l10n.notesRetry,
                    onRetry: () => ref.invalidate(templatesProvider(kind)),
                  ),
                ],
                data: (all) {
                  final builtins = [
                    for (final t in all)
                      if (t.isBuiltin) t,
                  ];
                  final custom = [
                    for (final t in all)
                      if (!t.isBuiltin) t,
                  ];
                  return [
                    _SectionTitle(l10n.templatesBuiltIn),
                    if (builtIn.hasError && builtins.isEmpty)
                      TfErrorState.component(
                        key: const ValueKey('templates-builtin-error'),
                        title: l10n.templatesBuiltInErrorTitle,
                        message: l10n.templatesBuiltInError,
                        retryLabel: l10n.notesRetry,
                        onRetry: () => ref.invalidate(builtInTemplatesProvider),
                      )
                    else if (builtins.isEmpty && builtIn.isLoading)
                      SizedBox(
                        height: 120,
                        child: TfSkeletonList(
                          semanticLabel: l10n.commonLoading,
                          rows: 2,
                        ),
                      )
                    else
                      for (final t in builtins)
                        TemplateCard(
                          key: ValueKey('template-${t.id}'),
                          template: t,
                          actions: _actions,
                        ),
                    _SectionTitle(l10n.templatesCustom),
                    if (custom.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: TfSpacing.s3,
                        ),
                        child: Text(
                          kind == TemplateKind.project
                              ? l10n.templatesCustomEmptyProject
                              : l10n.templatesCustomEmptyTask,
                          key: const ValueKey('templates-custom-empty'),
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: c.textSecondary),
                        ),
                      )
                    else
                      for (final t in custom)
                        TemplateCard(
                          key: ValueKey('template-${t.id}'),
                          template: t,
                          actions: _actions,
                        ),
                  ];
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, TfSpacing.s5, 0, TfSpacing.s2),
        child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        ),
      );
}

class TemplateCard extends ConsumerStatefulWidget {
  const TemplateCard(
      {super.key, required this.template, required this.actions});

  final TemplateRow template;
  final TemplatesActions actions;

  @override
  ConsumerState<TemplateCard> createState() => _TemplateCardState();
}

class _TemplateCardState extends ConsumerState<TemplateCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final t = widget.template;
    final items = ref.watch(templateItemsProvider(t.id));
    final count = items.value?.length;
    return Container(
      margin: const EdgeInsets.only(bottom: TfSpacing.s3),
      padding: const EdgeInsets.all(TfSpacing.s4),
      decoration: BoxDecoration(
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (t.emoji != null && t.emoji!.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: TfSpacing.s3),
                  child: Text(t.emoji!, style: theme.textTheme.titleLarge),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.name, style: theme.textTheme.titleMedium),
                    if (t.description != null && t.description!.isNotEmpty)
                      Text(
                        t.description!,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: c.textSecondary),
                      ),
                    if (count != null)
                      Text(
                        t.kind == 'project'
                            ? l10n.templatesCountProject(count)
                            : l10n.templatesCountTask(count),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: c.textSecondary),
                      ),
                  ],
                ),
              ),
              Builder(
                builder: (ctx) => TfIconButton(
                  icon: TfIcons.more,
                  semanticLabel: l10n.templatesMenuLabel(t.name),
                  onPressed: () => showTfMenu(
                    ctx,
                    anchor: ctx,
                    semanticLabel: l10n.templatesMenuLabel(t.name),
                    entries: [
                      TfMenuItem(
                        label: l10n.templatesUse,
                        onSelected: () => widget.actions.use(t),
                      ),
                      TfMenuItem(
                        label: l10n.templatesDuplicate,
                        onSelected: () => widget.actions.duplicate(t),
                      ),
                      if (!t.isBuiltin) ...[
                        TfMenuItem(
                          label: l10n.templatesEdit,
                          onSelected: () => widget.actions.edit(t),
                        ),
                        const TfMenuDivider(),
                        TfMenuItem(
                          label: l10n.templatesDelete,
                          destructive: true,
                          onSelected: () => widget.actions.delete(t),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s2),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s2,
            children: [
              TfButton.primary(
                label: l10n.templatesUse,
                onPressed: () => widget.actions.use(t),
              ),
              TfButton.tertiary(
                label:
                    _open ? l10n.templatesHideItems : l10n.templatesShowItems,
                onPressed: () => setState(() => _open = !_open),
              ),
            ],
          ),
          if (_open)
            items.when(
              skipLoadingOnReload: true,
              loading: () => const SizedBox.shrink(),
              error: (e, _) => Padding(
                padding: const EdgeInsets.only(top: TfSpacing.s2),
                child: Text(
                  l10n.templatesItemsError,
                  key: ValueKey('template-items-error-${t.id}'),
                ),
              ),
              data: (rows) => Padding(
                padding: const EdgeInsets.only(top: TfSpacing.s3),
                child: Column(
                  key: ValueKey('template-items-${t.id}'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (final i in rows) _ItemRow(item: i)],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});

  final TemplateItemRow item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final milestone = item.itemKind == 'milestone';
    final meta = <String>[
      if (milestone) l10n.templatesMilestoneMark,
      l10n.templatesDayOffset(item.dayOffset),
      if (item.priority != null) priorityName(l10n, item.priority!),
      if (item.estimateMinutes != null)
        l10n.readingMinutes(item.estimateMinutes!),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.title),
          Text(
            meta.join(' · '),
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
