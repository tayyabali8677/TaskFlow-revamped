/// The palette's content (S-83): a search field, type filter, grouped results
/// and a tip line. Shared by the desktop overlay and the full results screen.
///
/// Keyboard first: the field keeps focus and drives everything. Up and Down
/// move the selection, Enter opens it (or runs the command), Ctrl+Enter
/// completes a selected task, Tab and Shift+Tab step through the type filter,
/// Escape closes. The pointer works too: hover selects, a click opens.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/shortcuts/shortcut_registry.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import 'palette_choice.dart';
import 'palette_commands.dart';
import 'palette_controller.dart';
import 'recents_store.dart';
import 'search_registry.dart';

/// Results shown per group in the overlay; the rest wait behind "Show more".
const int paletteGroupDisplayLimit = 6;

class PaletteView extends ConsumerStatefulWidget {
  const PaletteView({
    super.key,
    required this.onChoice,
    required this.onClose,
    this.initialQuery = '',
    this.full = false,
    this.leading,
  });

  /// The user picked something that leaves the palette (open, run, show all).
  final ValueChanged<PaletteChoice> onChoice;

  /// The palette should go away without a choice (Escape, a finished write).
  final VoidCallback onClose;
  final String initialQuery;

  /// The full results screen: every fetched result, no overlay chrome.
  final bool full;

  /// Shown before the search field, for example a back button.
  final Widget? leading;

  @override
  ConsumerState<PaletteView> createState() => _PaletteViewState();
}

class _PaletteViewState extends ConsumerState<PaletteView> {
  late final TextEditingController _text =
      TextEditingController(text: widget.initialQuery);
  late final FocusNode _focus = FocusNode(
    debugLabel: 'palette input',
    onKeyEvent: _onKey,
  );
  final ScrollController _scroll = ScrollController();
  final Map<int, GlobalKey> _rowKeys = {};
  PaletteController? _controller;
  PaletteSources? _sources;
  int _ensuredIndex = -1;
  bool _busy = false;

  PaletteController get _c => _controller!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final container = ProviderScope.containerOf(context);
    final sources = PaletteSources.build(container, context.l10n);
    _sources = sources;
    _controller = PaletteController(
      sources: sources.sources,
      limit: widget.full ? 50 : 20,
      groupDisplayLimit: widget.full ? null : paletteGroupDisplayLimit,
      offerShowAll: !widget.full,
      initialQuery: widget.initialQuery,
    )
      ..setSuggested(sources.commandSource.suggested(suggestedCommandIds))
      ..addListener(_onChanged);
    unawaited(_loadRecents());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  Future<void> _loadRecents() async {
    try {
      final store = await ref.read(recentsStoreProvider.future);
      final searches = await store.searches();
      final items = await store.items();
      if (mounted) _c.setRecents(searches: searches, items: items);
    } on Object {
      // No history is a fine palette.
    }
  }

  @override
  void dispose() {
    _controller
      ?..removeListener(_onChanged)
      ..dispose();
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {});
    final index = _c.selectedIndex;
    if (index == _ensuredIndex) return;
    _ensuredIndex = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _rowKeys[index]?.currentContext;
      if (mounted && context != null && context.mounted) {
        Scrollable.ensureVisible(
          context,
          duration: Duration.zero,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (_controller == null) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final keyboard = HardwareKeyboard.instance;
    final command = keyboard.isControlPressed || keyboard.isMetaPressed;
    if (key == LogicalKeyboardKey.arrowDown &&
        AppShortcutRegistry.paletteMove.usesKey(key)) {
      _c.move(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp &&
        AppShortcutRegistry.paletteMove.usesKey(key)) {
      _c.move(-1);
      return KeyEventResult.handled;
    }
    if (event is KeyRepeatEvent) return KeyEventResult.ignored;
    if (AppShortcutRegistry.paletteFilter.usesKey(key)) {
      _c.cycleFilter(back: keyboard.isShiftPressed);
      return KeyEventResult.handled;
    }
    if (AppShortcutRegistry.paletteOpen.usesKey(key)) {
      // Not while an input method is still composing text.
      if (_text.value.composing.isValid && !_text.value.composing.isCollapsed) {
        return KeyEventResult.ignored;
      }
      final entry = _c.selected;
      if (entry != null) {
        unawaited(
          command && AppShortcutRegistry.paletteComplete.matches(event)
              ? _complete(entry)
              : _activate(entry),
        );
      }
      return KeyEventResult.handled;
    }
    if (AppShortcutRegistry.escape.usesKey(key)) {
      widget.onClose();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _setText(String value) {
    _text.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _c.setQuery(value);
    _focus.requestFocus();
  }

  Future<RecentsStore?> _recents() async {
    try {
      return await ref.read(recentsStoreProvider.future);
    } on Object {
      return null;
    }
  }

  /// Writes the history in the background: opening a result never waits for,
  /// or fails because of, a preference write.
  void _remember({SearchResult? opened}) {
    final text = _c.text;
    unawaited(() async {
      final store = await _recents();
      if (store == null) return;
      if (text.isNotEmpty) await store.addSearch(text);
      if (opened != null) await store.addItem(opened);
    }());
  }

  Future<void> _activate(PaletteEntry entry) async {
    switch (entry) {
      case RecentSearchEntry(:final query):
        _setText(query);
      case ResultEntry(:final result):
        _remember(opened: result);
        widget.onChoice(
          result.kind == SearchKind.command
              ? RunCommand(result.id)
              : OpenResult(result),
        );
      case ShowAllEntry(:final query):
        _remember();
        widget.onChoice(ShowAllResults(query));
      case CreateEntry(:final title):
        await _createTask(title);
    }
  }

  Future<void> _createTask(String title) async {
    if (_busy) return;
    final l10n = context.l10n;
    if (title.length > TaskDraft.titleMaxLength) {
      TfOverlayScope.maybeOf(context)?.showToast(
        TfToastData(
          message: l10n.paletteTitleTooLong,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
      return;
    }
    _busy = true;
    final repo = ref.read(taskRepositoryProvider);
    TaskRow? created;
    final ok = await runWrite(
      context,
      ref,
      where: 'palette.create',
      write: () async => created = await repo.create(title: title),
    );
    _busy = false;
    if (!ok || !mounted) return;
    final id = created!.id;
    showUndoToast(
      context,
      ref,
      message: l10n.paletteTaskAdded(title),
      debugLabel: 'palette.create',
      undo: () async {
        await repo.delete(id);
      },
    );
    widget.onClose();
  }

  /// Completes a task from the palette, which stays open so the next one can
  /// be triaged straight away.
  Future<void> _complete(PaletteEntry entry) async {
    if (entry is! ResultEntry ||
        entry.result.kind != SearchKind.task ||
        entry.result.completed ||
        _busy) {
      return;
    }
    _busy = true;
    final result = entry.result;
    final l10n = context.l10n;
    final repo = ref.read(taskRepositoryProvider);
    final ok = await runWrite(
      context,
      ref,
      where: 'palette.complete',
      message: l10n.paletteCompleteFailed,
      write: () async {
        await repo.complete(result.id);
      },
    );
    _busy = false;
    if (!ok || !mounted) return;
    showUndoToast(
      context,
      ref,
      message: l10n.paletteCompleted(result.title),
      debugLabel: 'palette.complete',
      undo: () async {
        await repo.reopen(result.id);
        if (mounted) _c.refresh();
      },
    );
    _c.refresh();
  }

  Future<void> _clearRecentSearches() async {
    final store = await _recents();
    await store?.clearSearches();
    if (mounted) _c.setRecents(items: await _recentItemsNow(store));
  }

  Future<List<SearchResult>> _recentItemsNow(RecentsStore? store) async =>
      await store?.items() ?? const [];

  String _kindLabel(AppLocalizations l10n, SearchKind kind) => switch (kind) {
        SearchKind.task => l10n.paletteKindTask,
        SearchKind.project => l10n.paletteKindProject,
        SearchKind.area => l10n.paletteKindArea,
        SearchKind.tag => l10n.paletteKindTag,
        SearchKind.setting => l10n.paletteKindSetting,
        SearchKind.command => l10n.paletteKindCommand,
        SearchKind.note => l10n.paletteKindNote,
      };

  IconData _iconFor(SearchResult r) {
    if (r.kind == SearchKind.command) {
      final commands = _sources?.commands ?? const <PaletteCommand>[];
      for (final c in commands) {
        if (c.id == r.id) return c.icon;
      }
      return TfIcons.search;
    }
    return switch (r.kind) {
      SearchKind.task =>
        r.completed ? TfIcons.check : TfIcons.destination[TfDestination.tasks]!,
      SearchKind.project => TfIcons.project,
      SearchKind.area => TfIcons.project,
      SearchKind.tag => TfIcons.tag,
      SearchKind.setting => TfIcons.destination[TfDestination.settings]!,
      SearchKind.command => TfIcons.search,
      SearchKind.note => TfIcons.destination[TfDestination.notes]!,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final controller = _c;
    final sections = controller.sections;
    final entries = controller.entries;
    final selected = controller.selectedIndex;

    // Rows are numbered across sections so a row knows its place in `entries`.
    var index = 0;
    final children = <Widget>[];
    for (final section in sections) {
      children.add(_sectionHeader(context, l10n, section));
      if (section.failed) {
        children.add(_failedNotice(context, l10n, section.kind!));
        continue;
      }
      for (final entry in section.entries) {
        children.add(_row(context, l10n, entry, index, index == selected,
            showKind: section.type == PaletteSectionType.recentItems));
        index++;
      }
    }
    if (controller.text.isNotEmpty && controller.noResults) {
      children.add(_noResults(context, l10n));
    }
    // Footer entries (Create task, Show more results) follow the sections.
    while (index < entries.length) {
      children
          .add(_row(context, l10n, entries[index], index, index == selected));
      index++;
    }
    if (controller.text.isNotEmpty && controller.loading && entries.isEmpty) {
      children.add(Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Semantics(
          liveRegion: true,
          child: Text(
            l10n.paletteSearching,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: c.textMuted),
          ),
        ),
      ));
    }

    final field = TfSearchField(
      key: const ValueKey('palette-input'),
      controller: _text,
      focusNode: _focus,
      clearLabel: l10n.paletteClear,
      hintText: l10n.paletteInputHint,
      semanticLabel: l10n.paletteInputLabel,
      onChanged: _c.setQuery,
    );

    return Column(
      mainAxisSize: widget.full ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              TfSpacing.s5, TfSpacing.s5, TfSpacing.s5, TfSpacing.s3),
          child: widget.leading == null
              ? field
              : Row(children: [
                  widget.leading!,
                  const SizedBox(width: TfSpacing.s3),
                  Expanded(child: field),
                ]),
        ),
        _filters(context, l10n),
        Flexible(
          fit: widget.full ? FlexFit.tight : FlexFit.loose,
          child: ListView(
            controller: _scroll,
            shrinkWrap: !widget.full,
            padding: const EdgeInsets.symmetric(
                horizontal: TfSpacing.s3, vertical: TfSpacing.s2),
            children: children,
          ),
        ),
        if (!widget.full)
          Padding(
            padding: const EdgeInsets.fromLTRB(
                TfSpacing.s5, TfSpacing.s3, TfSpacing.s5, TfSpacing.s4),
            child: Text(
              l10n.paletteTip,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: c.textMuted),
            ),
          ),
      ],
    );
  }

  Widget _filters(BuildContext context, AppLocalizations l10n) {
    return Semantics(
      container: true,
      label: l10n.paletteFilterLabel,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
            horizontal: TfSpacing.s5, vertical: TfSpacing.s2),
        child: Row(
          children: [
            for (final kind in _c.filters)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: TfSpacing.s3),
                child: TfChip.selectable(
                  key: ValueKey('palette-filter-${kind?.name ?? 'all'}'),
                  label: kind == null
                      ? l10n.paletteFilterAll
                      : _kindLabel(l10n, kind),
                  selected: _c.filter == kind,
                  onSelectedChanged: (_) {
                    _c.setFilter(kind);
                    _focus.requestFocus();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(
    BuildContext context,
    AppLocalizations l10n,
    PaletteSection section,
  ) {
    final c = TfColorSet.of(context);
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
          color: c.textSecondary,
          fontWeight: FontWeight.w600,
        );
    final title = switch (section.type) {
      PaletteSectionType.suggested => l10n.paletteSuggested,
      PaletteSectionType.recentSearches => l10n.paletteRecentSearches,
      PaletteSectionType.recentItems => l10n.paletteRecentItems,
      PaletteSectionType.group => _kindLabel(l10n, section.kind!),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          TfSpacing.s3, TfSpacing.s4, TfSpacing.s3, TfSpacing.s2),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                key: ValueKey(
                    'palette-section-${section.kind?.name ?? section.type.name}'),
                style: style,
              ),
            ),
          ),
          if (section.type == PaletteSectionType.recentSearches)
            TfButton.tertiary(
              label: l10n.paletteClearRecents,
              onPressed: () => unawaited(_clearRecentSearches()),
            ),
        ],
      ),
    );
  }

  Widget _failedNotice(
    BuildContext context,
    AppLocalizations l10n,
    SearchKind kind,
  ) {
    final c = TfColorSet.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: TfSpacing.s3, vertical: TfSpacing.s2),
      child: Text(
        l10n.paletteGroupFailed(_kindLabel(l10n, kind)),
        key: ValueKey('palette-failed-${kind.name}'),
        style: Theme.of(context)
            .textTheme
            .bodyMedium
            ?.copyWith(color: c.warningText),
      ),
    );
  }

  Widget _noResults(BuildContext context, AppLocalizations l10n) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          TfSpacing.s3, TfSpacing.s4, TfSpacing.s3, TfSpacing.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.paletteNoResults(_c.text), style: theme.bodyLarge),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.paletteNoResultsHint,
            style: theme.bodyMedium?.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    AppLocalizations l10n,
    PaletteEntry entry,
    int index,
    bool selected, {
    bool showKind = false,
  }) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context).textTheme;
    final key = _rowKeys.putIfAbsent(index, GlobalKey.new);

    final IconData icon;
    final String title;
    String? subtitle;
    var actions = const <Widget>[];
    switch (entry) {
      case ResultEntry(:final result):
        icon = _iconFor(result);
        title = result.title;
        // Groups are titled by their kind; only mixed lists name it per row.
        final parts = [
          if (showKind) _kindLabel(l10n, result.kind),
          if (result.subtitle != null && result.subtitle!.isNotEmpty)
            result.subtitle!,
        ];
        subtitle = parts.isEmpty ? null : parts.join(' \u00b7 ');
        if (selected && result.kind != SearchKind.command) {
          actions = [
            TfButton.primary(
              key: const ValueKey('palette-open'),
              label: l10n.paletteActionOpen,
              onPressed: () => unawaited(_activate(entry)),
            ),
            if (result.kind == SearchKind.task && !result.completed)
              TfButton.secondary(
                key: const ValueKey('palette-complete'),
                label: l10n.paletteActionComplete,
                onPressed: () => unawaited(_complete(entry)),
              ),
          ];
        }
      case RecentSearchEntry(:final query):
        icon = TfIcons.search;
        title = query;
      case CreateEntry(:final title):
        icon = TfIcons.add;
        return _rowShell(
          key: key,
          index: index,
          selected: selected,
          entry: entry,
          icon: icon,
          title: l10n.paletteCreateTask(title),
          subtitle: null,
          actions: const [],
          semanticKey: const ValueKey('palette-create'),
        );
      case ShowAllEntry():
        icon = TfIcons.chevronRight;
        title = l10n.paletteShowAll;
    }
    return _rowShell(
      key: key,
      index: index,
      selected: selected,
      entry: entry,
      icon: icon,
      title: title,
      subtitle: subtitle,
      actions: actions,
      theme: theme,
      colors: c,
    );
  }

  Widget _rowShell({
    required GlobalKey key,
    required int index,
    required bool selected,
    required PaletteEntry entry,
    required IconData icon,
    required String title,
    required String? subtitle,
    required List<Widget> actions,
    TextTheme? theme,
    TfColorSet? colors,
    Key? semanticKey,
  }) {
    final c = colors ?? TfColorSet.of(context);
    final text = theme ?? Theme.of(context).textTheme;
    return Semantics(
      key: semanticKey,
      button: true,
      selected: selected,
      explicitChildNodes: true,
      // The row speaks as one named button; its action buttons stay their own
      // nodes (P9-T07: no unnamed tap target).
      label: [title, if (subtitle != null && subtitle.isNotEmpty) subtitle]
          .join(', '),
      onTap: () => unawaited(_activate(entry)),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onHover: (_) => _c.select(index),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: () => unawaited(_activate(entry)),
          child: Container(
            key: key,
            margin: const EdgeInsets.symmetric(vertical: 1),
            padding: const EdgeInsets.symmetric(
                horizontal: TfSpacing.s3, vertical: TfSpacing.s3),
            decoration: BoxDecoration(
              color: selected ? c.accentSubtle : null,
              borderRadius: BorderRadius.circular(TfRadius.md),
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                // The actions sit beside the text only when there is room for them at
                // the current text scale.
                final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
                final wide = box.maxWidth >= 520 * (scale < 1 ? 1 : scale);
                final labels = ExcludeSemantics(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: c.textPrimary,
                      ),
                    ),
                    if (subtitle != null && subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: c.textMuted),
                      ),
                  ],
                ));
                final head = Row(
                  children: [
                    Icon(icon, size: TfIcons.dense, color: c.textSecondary),
                    const SizedBox(width: TfSpacing.s4),
                    Expanded(child: labels),
                    if (wide && actions.isNotEmpty) ..._spaced(actions),
                  ],
                );
                if (wide || actions.isEmpty) return head;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    head,
                    const SizedBox(height: TfSpacing.s3),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                          start: TfIcons.dense + TfSpacing.s4),
                      child: Wrap(
                        spacing: TfSpacing.s3,
                        runSpacing: TfSpacing.s3,
                        children: actions,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _spaced(List<Widget> actions) => [
        for (final a in actions) ...[const SizedBox(width: TfSpacing.s3), a],
      ];
}
