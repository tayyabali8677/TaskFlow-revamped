/// The Today dashboard (P7-T29, S-01): the widgets the person chose, in the
/// order they chose, and the editor that changes them.
///
/// **Reading.** The stored widgets that show, in order, in a grid of one, two
/// or three columns by width (the built-in panels always take the full width;
/// the new ones span one, two or all columns by their size hint). While the
/// layout loads, if it fails to load, or when nothing was ever stored, the
/// default layout shows: the panels Today always had. A widget of a hidden
/// module is not drawn and not offered.
///
/// **Arranging.** "Customise" turns every widget into a framed row with Move
/// up, Move down, Settings, a size choice, Hide (or Remove, for the new kinds)
/// and an Add widget button. Everything is a plain button, so the whole editor
/// works from the keyboard and on a phone without dragging; no gesture is the
/// only way to do anything. Every write has a guarded Undo.
///
/// **Layouts (P12-T06).** Today shows one of three presets (Simple, Balanced,
/// Full dashboard) or the person's own stored arrangement (Custom). A preset is
/// drawn from code and never written; the editor always arranges Custom, and
/// the first change made there switches Today to it. Trying a preset never
/// touches the stored rows, so "Back to Custom" returns to them unchanged.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../l10n/l10n.dart';
import '../onboarding/modules.dart';
import '../onboarding/onboarding_providers.dart';
import 'dashboard_actions.dart';
import 'dashboard_config_dialog.dart';
import 'dashboard_labels.dart';
import 'dashboard_model.dart';
import 'dashboard_providers.dart';
import 'dashboard_widgets.dart';
import 'panels/today_panel.dart';
import 'today_board_providers.dart';

/// Draws a built-in panel; given by the Today screen, which owns them.
typedef BuiltinPanelBuilder = Widget Function(
  BuildContext context,
  DashboardKind kind,
);

/// "Customise" and "Done".
class DashboardEditToggle extends ConsumerWidget {
  const DashboardEditToggle({super.key, this.compact = false});

  /// An icon button for a phone's one-row header ("Done" stays a button).
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final editing = ref.watch(dashboardEditModeProvider);
    return IntrinsicWidth(
      child: editing
          ? TfButton.primary(
              key: const ValueKey('dash-done'),
              label: l10n.dashwDone,
              onPressed: () =>
                  ref.read(dashboardEditModeProvider.notifier).set(false),
            )
          : compact
              ? TfIconButton(
                  key: const ValueKey('dash-customise'),
                  icon: TfIcons.customise,
                  semanticLabel: l10n.dashwCustomise,
                  tooltip: l10n.dashwCustomise,
                  onPressed: () =>
                      ref.read(dashboardEditModeProvider.notifier).set(true),
                )
              : TfButton.tertiary(
                  key: const ValueKey('dash-customise'),
                  label: l10n.dashwCustomise,
                  onPressed: () =>
                      ref.read(dashboardEditModeProvider.notifier).set(true),
                ),
    );
  }
}

class DashboardBoard extends ConsumerWidget {
  const DashboardBoard({
    super.key,
    required this.builtin,
    this.twoPane = false,
  });

  final BuiltinPanelBuilder builtin;

  /// Wide windows split the board: the task panels take about two thirds on
  /// the left, every other panel and widget stacks in the third on the right.
  /// Narrow widths, and arranging, keep the single flow.
  final bool twoPane;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(todayBoardProvider);
    final layout = board.shown;
    final modules =
        ref.watch(moduleSelectionProvider).asData?.value ?? ModuleSelection.all;
    final editing = ref.watch(dashboardEditModeProvider);

    if (editing) {
      return _Editor(
        layout: board.custom,
        modules: modules,
        builtin: builtin,
        preset: board.layout.isPreset ? board.layout : null,
      );
    }
    final visible = layout.visible(modules);
    if (visible.isEmpty) {
      return const _NothingShown();
    }
    // Only when the task panels are there to be the main pane.
    if (twoPane && visible.any((i) => i.kind.main)) {
      return LayoutBuilder(
        builder: (context, box) => box.maxWidth >= dashboardTwoPaneWidth
            ? _TwoPane(
                items: [
                  ...visible,
                  // Until the person customises, the side pane also shows
                  // today's focus time (the Focus widget, offered but not
                  // stored), so it is never just the rituals.
                  if (board.layout == TodayLayout.custom &&
                      !layout.stored &&
                      modules.isEnabled(AppModule.focus))
                    const DashboardItem(
                      id: 'default:focus',
                      kind: DashboardKind.focus,
                      config: DashboardConfig.empty,
                      size: DashboardSize.small,
                      enabled: true,
                      hlc: '',
                    ),
                ],
                builtin: builtin,
              )
            : _Grid(items: visible, builtin: builtin),
      );
    }
    return _Grid(items: visible, builtin: builtin);
  }
}

/// Content width from which the board splits into a main and a side pane.
const double dashboardTwoPaneWidth = 840;

/// Main pane (flex 2) and side pane (flex 1) side by side. The side pane is
/// set off by a hairline, not a card, because several of its panels draw
/// nothing when they have nothing to show and an empty frame would be worse.
class _TwoPane extends StatelessWidget {
  const _TwoPane({required this.items, required this.builtin});

  final List<DashboardItem> items;
  final BuiltinPanelBuilder builtin;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final main = [
      for (final i in items)
        if (i.kind.main) i
    ];
    final side = [
      for (final i in items)
        if (!i.kind.main) i
    ];
    // A hairline sets off a side pane of built-in panels (some draw nothing
    // when empty); cards carry their own frame.
    final hairline = side.every((i) => i.kind.builtin);
    Widget column(List<DashboardItem> list) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, item) in list.indexed)
              Padding(
                padding: EdgeInsets.only(
                  top: item.kind.builtin
                      ? 0
                      : (i > 0 && list[i - 1].kind.builtin
                          ? TfSpacing.s5
                          : TfSpacing.s3),
                  bottom: item.kind.builtin ? 0 : TfSpacing.s3,
                ),
                child: KeyedSubtree(
                  key: ValueKey('dash-${item.id}'),
                  child: _content(context, item, builtin),
                ),
              ),
          ],
        );
    if (side.isEmpty) return column(main);
    return Row(
      key: const ValueKey('dash-two-pane'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 2, child: column(main)),
        const SizedBox(width: TfSpacing.s6),
        Expanded(
          child: hairline
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    border: BorderDirectional(
                      start: BorderSide(color: c.borderDivider),
                    ),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsetsDirectional.only(start: TfSpacing.s6),
                    child: column(side),
                  ),
                )
              : column(side),
        ),
      ],
    );
  }
}

Widget _content(
  BuildContext context,
  DashboardItem item,
  BuiltinPanelBuilder builtin,
) =>
    item.kind.builtin
        ? builtin(context, item.kind)
        : item.kind.panel
            ? TodayPanel(item: item)
            : DashboardWidgetBody(item: item);

class _NothingShown extends StatelessWidget {
  const _NothingShown();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('dash-nothing'),
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.dashwNothingTitle,
              style: theme.textTheme.labelLarge,
            ),
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.dashwNothingBody,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: TfColorSet.of(context).textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// The widgets packed into rows of at most the column count.
class _Grid extends StatelessWidget {
  const _Grid({required this.items, required this.builtin});

  final List<DashboardItem> items;
  final BuiltinPanelBuilder builtin;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final columns = dashboardColumns(box.maxWidth);
        final rows = <List<DashboardItem>>[];
        var used = 0;
        for (final item in items) {
          final span = dashboardSpan(item, columns);
          if (rows.isEmpty || used + span > columns) {
            rows.add([item]);
            used = span;
          } else {
            rows.last.add(item);
            used += span;
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++)
              _GridRow(
                columns: columns,
                row: rows[i],
                builtin: builtin,
                // A Today panel after a built-in one (the task list) gets air
                // above it; the built-ins carry no bottom spacing of their own.
                gapAbove: i > 0 &&
                    rows[i].any((x) => x.kind.panel) &&
                    rows[i - 1].every((x) => x.kind.builtin),
              ),
          ],
        );
      },
    );
  }
}

class _GridRow extends StatelessWidget {
  const _GridRow({
    required this.columns,
    required this.row,
    required this.builtin,
    this.gapAbove = false,
  });

  final bool gapAbove;

  final int columns;
  final List<DashboardItem> row;
  final BuiltinPanelBuilder builtin;

  @override
  Widget build(BuildContext context) {
    // A row of built-in panels carries its own spacing; a row of cards gets a
    // gap below it.
    final cards = row.any((i) => !i.kind.builtin);
    var used = 0;
    final children = <Widget>[];
    for (final item in row) {
      final span = dashboardSpan(item, columns);
      used += span;
      if (children.isNotEmpty) {
        children.add(const SizedBox(width: TfSpacing.s4));
      }
      children.add(
        Expanded(
          flex: span,
          child: KeyedSubtree(
            key: ValueKey('dash-${item.id}'),
            child: _content(context, item, builtin),
          ),
        ),
      );
    }
    if (used < columns) {
      children
        ..add(const SizedBox(width: TfSpacing.s4))
        ..add(Spacer(flex: columns - used));
    }
    final Widget body = row.length == 1 && used == columns
        ? KeyedSubtree(
            key: ValueKey('dash-${row.single.id}'),
            child: _content(context, row.single, builtin),
          )
        : Row(crossAxisAlignment: CrossAxisAlignment.start, children: children);
    return Padding(
      padding: EdgeInsets.only(
        top: gapAbove ? TfSpacing.s5 : 0,
        bottom: cards ? TfSpacing.s4 : 0,
      ),
      child: body,
    );
  }
}

// ─── Arranging ──────────────────────────────────────────────────────────

class _Editor extends ConsumerWidget {
  const _Editor({
    required this.layout,
    required this.modules,
    required this.builtin,
    this.preset,
  });

  final DashboardLayout layout;
  final ModuleSelection modules;
  final BuiltinPanelBuilder builtin;

  /// The preset Today shows while the person arranges Custom, if any.
  final TodayLayout? preset;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final kind = await showTfPanel<DashboardKind>(
      context,
      title: context.l10n.dashwAddTitle,
      closeLabel: context.l10n.dashwPanelClose,
      resizeLabel: context.l10n.dashwPanelResize,
      compact: TfPanelCompact.bottomSheet,
      builder: (_) => _AddPanel(kinds: addableKinds(layout, modules)),
    );
    if (kind == null || !context.mounted) return;
    var config = DashboardConfig.empty;
    if (kind.configurable) {
      final chosen = await showDashboardConfigDialog(
        context,
        kind: kind,
        initial: config,
        adding: true,
      );
      if (chosen == null || !context.mounted) return;
      config = chosen;
    }
    await DashboardActions(context, ref).add(layout, kind, config);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final items = layout.arrangeable(modules);
    final shown = [
      for (final i in items)
        if (i.enabled) i
    ];
    return Column(
      key: const ValueKey('dash-editor'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (preset case final p?) ...[
          TfBanner(
            key: const ValueKey('dash-preset-note'),
            kind: TfBannerKind.info,
            message: l10n.tdashEditPresetNote(todayLayoutName(l10n, p)),
          ),
          const SizedBox(height: TfSpacing.s4),
        ],
        Text(
          l10n.dashwEditHint,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: TfColorSet.of(context).textSecondary,
              ),
        ),
        const SizedBox(height: TfSpacing.s3),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfButton.secondary(
              key: const ValueKey('dash-add'),
              label: l10n.dashwAdd,
              onPressed: () => _add(context, ref),
            ),
          ),
        ),
        const SizedBox(height: TfSpacing.s5),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s4),
            child: item.enabled
                ? _EditFrame(
                    key: ValueKey('dash-edit-${item.id}'),
                    layout: layout,
                    modules: modules,
                    item: item,
                    isFirst: identical(shown.first, item),
                    isLast: identical(shown.last, item),
                    child: _content(context, item, builtin),
                  )
                : _HiddenRow(
                    key: ValueKey('dash-edit-${item.id}'),
                    layout: layout,
                    item: item,
                  ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfButton.primary(
              key: const ValueKey('dash-done-bottom'),
              label: l10n.dashwDone,
              onPressed: () =>
                  ref.read(dashboardEditModeProvider.notifier).set(false),
            ),
          ),
        ),
        const SizedBox(height: TfSpacing.s5),
      ],
    );
  }
}

class _EditFrame extends ConsumerWidget {
  const _EditFrame({
    super.key,
    required this.layout,
    required this.modules,
    required this.item,
    required this.isFirst,
    required this.isLast,
    required this.child,
  });

  final DashboardLayout layout;
  final ModuleSelection modules;
  final DashboardItem item;
  final bool isFirst;
  final bool isLast;
  final Widget child;

  Future<void> _configure(BuildContext context, WidgetRef ref) async {
    final config = await showDashboardConfigDialog(
      context,
      kind: item.kind,
      initial: item.config,
      adding: false,
    );
    if (config == null || !context.mounted) return;
    await DashboardActions(context, ref).configure(layout, item, config);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final name = dashboardKindName(l10n, item.kind);
    final actions = DashboardActions(context, ref);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: c.borderInteractive),
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      name,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ),
                TfIconButton(
                  key: const ValueKey('dash-up'),
                  icon: TfIcons.moveUp,
                  semanticLabel: l10n.dashwMoveUp(name),
                  onPressed: isFirst
                      ? null
                      : () => actions.move(layout, modules, item, up: true),
                ),
                TfIconButton(
                  key: const ValueKey('dash-down'),
                  icon: TfIcons.moveDown,
                  semanticLabel: l10n.dashwMoveDown(name),
                  onPressed: isLast
                      ? null
                      : () => actions.move(layout, modules, item, up: false),
                ),
                if (item.kind.configurable)
                  TfIconButton(
                    key: const ValueKey('dash-configure'),
                    icon: TfIcons.edit,
                    semanticLabel: l10n.dashwConfigure(name),
                    onPressed: () => _configure(context, ref),
                  ),
              ],
            ),
            if (item.kind.sizeable) ...[
              const SizedBox(height: TfSpacing.s3),
              TfSegmentedControl<DashboardSize>(
                semanticLabel: l10n.dashwSizeOf(name),
                segments: [
                  for (final s in DashboardSize.values)
                    TfSegment(value: s, label: dashboardSizeName(l10n, s)),
                ],
                value: item.size,
                onChanged: (s) => actions.setSize(layout, item, s),
              ),
            ],
            const SizedBox(height: TfSpacing.s3),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s2,
              children: [
                IntrinsicWidth(
                  child: TfButton.tertiary(
                    key: const ValueKey('dash-hide'),
                    label: l10n.dashwHide,
                    onPressed: () =>
                        actions.setEnabled(layout, item, enabled: false),
                  ),
                ),
                if (!item.kind.builtin)
                  IntrinsicWidth(
                    child: TfButton.tertiary(
                      key: const ValueKey('dash-remove'),
                      label: l10n.dashwRemove,
                      onPressed: () => actions.remove(item, name),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: TfSpacing.s3),
            // The content is a preview while arranging: nothing in it can be
            // tapped or focused.
            ExcludeFocus(
              child: IgnorePointer(
                child: Opacity(opacity: 0.7, child: child),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HiddenRow extends ConsumerWidget {
  const _HiddenRow({super.key, required this.layout, required this.item});

  final DashboardLayout layout;
  final DashboardItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final name = dashboardKindName(l10n, item.kind);
    final actions = DashboardActions(context, ref);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s2,
          children: [
            Text(
              l10n.dashwHiddenRow(name),
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: c.textSecondary),
            ),
            Wrap(
              spacing: TfSpacing.s3,
              children: [
                IntrinsicWidth(
                  child: TfButton.secondary(
                    key: const ValueKey('dash-show'),
                    label: l10n.dashwShow,
                    onPressed: () =>
                        actions.setEnabled(layout, item, enabled: true),
                  ),
                ),
                if (!item.kind.builtin)
                  IntrinsicWidth(
                    child: TfButton.tertiary(
                      key: const ValueKey('dash-remove'),
                      label: l10n.dashwRemove,
                      onPressed: () => actions.remove(item, name),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The kinds that can be added, each with a sentence and an Add button.
class _AddPanel extends StatelessWidget {
  const _AddPanel({required this.kinds});

  final List<DashboardKind> kinds;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    // A column in a scroll view: as a bottom sheet the parent already scrolls
    // and gives an unbounded height, which a ListView cannot take.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(TfSpacing.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final kind in kinds)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dashboardKindName(l10n, kind),
                    style: text.labelLarge,
                  ),
                  const SizedBox(height: TfSpacing.s1),
                  Text(
                    dashboardKindDescription(l10n, kind),
                    style: text.bodyMedium?.copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: TfSpacing.s3),
                  IntrinsicWidth(
                    child: TfButton.secondary(
                      key: ValueKey('dash-add-${kind.name}'),
                      label: l10n.dashwAddNamed(dashboardKindName(l10n, kind)),
                      onPressed: () => Navigator.of(context).pop(kind),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Layout choice (P12-T06) ────────────────────────────────────────────

/// Switches Today to [layout]. A failed write says so and changes nothing.
Future<void> chooseTodayLayout(
  BuildContext context,
  WidgetRef ref,
  TodayLayout layout,
) async {
  await runWrite(
    context,
    ref,
    where: 'today.layout',
    message: context.l10n.tdashLayoutFailed,
    write: () => ref.read(todayLayoutProvider.notifier).set(layout),
  );
}

/// "Layout: Balanced": a menu of the three presets and Custom, the current
/// one checked. On Today beside Customise.
class TodayLayoutButton extends ConsumerWidget {
  const TodayLayoutButton({super.key, this.compact = false});

  /// An icon button for a phone's one-row header.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final current = ref.watch(todayBoardProvider).layout;
    final label = l10n.tdashLayoutButton(todayLayoutName(l10n, current));
    void open(BuildContext anchor) => showTfMenu(
          context,
          anchor: anchor,
          semanticLabel: l10n.tdashLayoutLabel,
          entries: [
            for (final l in TodayLayout.values)
              TfMenuItem(
                label: todayLayoutName(l10n, l),
                checked: l == current,
                onSelected: () => chooseTodayLayout(context, ref, l),
              ),
          ],
        );
    return Builder(
      builder: (anchor) => compact
          ? TfIconButton(
              key: const ValueKey('dash-layout'),
              icon: TfIcons.layout,
              semanticLabel: label,
              tooltip: label,
              onPressed: () => open(anchor),
            )
          : IntrinsicWidth(
              child: TfButton.tertiary(
                key: const ValueKey('dash-layout'),
                label: label,
                onPressed: () => open(anchor),
              ),
            ),
    );
  }
}

/// While a preset shows over a stored Custom layout: a quiet line that says
/// the custom layout is kept, and the way back to it.
class TodayPresetNote extends ConsumerWidget {
  const TodayPresetNote({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(todayBoardProvider);
    if (!board.layout.isPreset || !board.custom.stored) {
      return const SizedBox.shrink();
    }
    if (ref.watch(dashboardEditModeProvider)) return const SizedBox.shrink();
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    return Padding(
      key: const ValueKey('dash-preset-offer'),
      padding: const EdgeInsets.only(bottom: TfSpacing.s4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: TfSpacing.s3,
        runSpacing: TfSpacing.s1,
        children: [
          Text(
            l10n.tdashLayoutPresetNote(todayLayoutName(l10n, board.layout)),
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: c.textSecondary),
          ),
          IntrinsicWidth(
            child: TfButton.tertiary(
              key: const ValueKey('dash-back-custom'),
              label: l10n.tdashLayoutBackToCustom,
              onPressed: () =>
                  chooseTodayLayout(context, ref, TodayLayout.custom),
            ),
          ),
        ],
      ),
    );
  }
}
