/// The keyboard shortcut reference (S-94): every registered shortcut, grouped
/// by where it works, with a search box.
///
/// Built from `AppShortcutRegistry.all`, never from a hand-kept list, so it shows
/// what the handlers actually read. Opened by Ctrl/Cmd+/ and from Help; on a
/// computer it is a dialog, on a phone a sheet (reachable from Help only, and
/// it says it needs a keyboard).
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/shortcuts/shortcut_registry.dart';
import '../../../l10n/l10n.dart';

/// What the reference shows for one shortcut.
@immutable
final class ShortcutEntry {
  const ShortcutEntry({
    required this.spec,
    required this.keys,
    required this.description,
  });

  final ShortcutSpec spec;

  /// Alternatives, each already readable (`Ctrl+K`, `J`).
  final List<String> keys;
  final String description;

  String get keysText => keys.join('  /  ');

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return '$description $keysText'.toLowerCase().contains(q);
  }
}

/// The localised description of [id], or null for an id with none (the
/// registry test fails on that).
String? shortcutDescription(AppLocalizations l10n, String id) => switch (id) {
      'palette' => l10n.kbdDescPalette,
      'capture' => l10n.kbdDescCapture,
      'undo' => l10n.kbdDescUndo,
      'shortcutsHelp' => l10n.kbdDescShortcutsHelp,
      'escape' => l10n.kbdDescEscape,
      'listNext' => l10n.kbdDescListNext,
      'listPrevious' => l10n.kbdDescListPrevious,
      'listExtend' => l10n.kbdDescListExtend,
      'listFirst' => l10n.kbdDescListFirst,
      'listLast' => l10n.kbdDescListLast,
      'listToggle' => l10n.kbdDescListToggle,
      'listSelectAll' => l10n.kbdDescListSelectAll,
      'listReorder' => l10n.kbdDescListReorder,
      'listDelete' => l10n.kbdDescListDelete,
      'detailEdit' => l10n.kbdDescDetailEdit,
      'detailComplete' => l10n.kbdDescDetailComplete,
      'detailResize' => l10n.kbdDescDetailResize,
      'receiptStep' => l10n.kbdDescReceiptStep,
      'ganttBar' => l10n.kbdDescGanttBar,
      'whiteboardUndo' => l10n.kbdDescWhiteboardUndo,
      'whiteboardRedo' => l10n.kbdDescWhiteboardRedo,
      'whiteboardDuplicate' => l10n.kbdDescWhiteboardDuplicate,
      'formSave' => l10n.kbdDescFormSave,
      'noteLink' => l10n.kbdDescNoteLink,
      'noteSave' => l10n.kbdDescNoteSave,
      'keypadDigits' => l10n.kbdDescKeypadDigits,
      'keypadDecimal' => l10n.kbdDescKeypadDecimal,
      'keypadBackspace' => l10n.kbdDescKeypadBackspace,
      'keypadClear' => l10n.kbdDescKeypadClear,
      'paletteMove' => l10n.kbdDescPaletteMove,
      'paletteFilter' => l10n.kbdDescPaletteFilter,
      'paletteOpen' => l10n.kbdDescPaletteOpen,
      'paletteComplete' => l10n.kbdDescPaletteComplete,
      'inboxToday' => l10n.kbdDescInboxToday,
      'inboxTomorrow' => l10n.kbdDescInboxTomorrow,
      'inboxDate' => l10n.kbdDescInboxDate,
      'inboxProject' => l10n.kbdDescInboxProject,
      'inboxPriority' => l10n.kbdDescInboxPriority,
      'inboxSomeday' => l10n.kbdDescInboxSomeday,
      'inboxComplete' => l10n.kbdDescInboxComplete,
      'inboxOpen' => l10n.kbdDescInboxOpen,
      'inboxSort' => l10n.kbdDescInboxSort,
      'ritualStep' => l10n.kbdDescRitualStep,
      _ => null,
    };

/// How one key reads. Letters and digits show themselves; the rest are words
/// from the ARB (or arrows).
String keyName(AppLocalizations l10n, LogicalKeyboardKey key) {
  if (key == LogicalKeyboardKey.enter) return l10n.kbdKeyEnter;
  if (key == LogicalKeyboardKey.escape) return l10n.kbdKeyEsc;
  if (key == LogicalKeyboardKey.delete) return l10n.kbdKeyDelete;
  if (key == LogicalKeyboardKey.backspace) return l10n.kbdKeyBackspace;
  if (key == LogicalKeyboardKey.home) return l10n.kbdKeyHome;
  if (key == LogicalKeyboardKey.end) return l10n.kbdKeyEnd;
  if (key == LogicalKeyboardKey.space) return l10n.kbdKeySpace;
  if (key == LogicalKeyboardKey.arrowUp) return '↑';
  if (key == LogicalKeyboardKey.arrowDown) return '↓';
  if (key == LogicalKeyboardKey.arrowLeft) return '←';
  if (key == LogicalKeyboardKey.arrowRight) return '→';
  final label = key.keyLabel;
  return label.isEmpty ? key.debugName ?? '' : label.toUpperCase();
}

/// One chord as text: `Ctrl+Shift+K`. [mac] swaps Ctrl for Cmd.
String chordText(AppLocalizations l10n, KeyChord chord, {required bool mac}) {
  final parts = <String>[
    if (chord.command) mac ? l10n.kbdKeyCmd : l10n.kbdKeyCtrl,
    if (chord.alt) l10n.kbdKeyAlt,
    if (chord.shift) l10n.kbdKeyShift,
    keyName(l10n, chord.key),
  ];
  return parts.join('+');
}

/// The entries of every context that has any, in registry order.
Map<ShortcutContext, List<ShortcutEntry>> shortcutEntries(
  AppLocalizations l10n, {
  required bool mac,
  List<ShortcutSpec> specs = AppShortcutRegistry.all,
}) {
  final out = <ShortcutContext, List<ShortcutEntry>>{};
  for (final spec in specs) {
    final description = shortcutDescription(l10n, spec.id);
    if (description == null) continue;
    final keys = spec.keyLabel != null
        ? [spec.keyLabel!]
        : [for (final c in spec.chords) chordText(l10n, c, mac: mac)];
    out.putIfAbsent(spec.context, () => []).add(
          ShortcutEntry(spec: spec, keys: keys, description: description),
        );
  }
  return out;
}

String _groupTitle(AppLocalizations l10n, ShortcutContext c) => switch (c) {
      ShortcutContext.global => l10n.kbdGroupGlobal,
      ShortcutContext.list => l10n.kbdGroupList,
      ShortcutContext.editor => l10n.kbdGroupEditor,
      ShortcutContext.timer => l10n.kbdGroupTimer,
    };

/// The searchable, grouped list. Used in the dialog, the sheet and the Help
/// page, so all three can never disagree.
class ShortcutsReferenceBody extends StatefulWidget {
  const ShortcutsReferenceBody({super.key, this.autofocusSearch = false});

  final bool autofocusSearch;

  @override
  State<ShortcutsReferenceBody> createState() => _ShortcutsReferenceBodyState();
}

class _ShortcutsReferenceBodyState extends State<ShortcutsReferenceBody> {
  final TextEditingController _search = TextEditingController();
  final FocusNode _focus = FocusNode();
  String _query = '';

  @override
  void initState() {
    super.initState();
    if (widget.autofocusSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _clear() {
    _search.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    final groups = shortcutEntries(l10n, mac: mac);
    final visible = <ShortcutContext, List<ShortcutEntry>>{
      for (final e in groups.entries)
        if (e.value.any((s) => s.matches(_query)))
          e.key: [
            for (final s in e.value)
              if (s.matches(_query)) s
          ],
    };
    final searching = _query.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (tfIsTouchPlatform(context))
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s3),
            child: Text(
              l10n.kbdHardwareNote,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
        TfSearchField(
          controller: _search,
          focusNode: _focus,
          hintText: l10n.kbdSearchHint,
          semanticLabel: l10n.kbdSearchLabel,
          clearLabel: l10n.kbdSearchClear,
          onChanged: (v) => setState(() => _query = v),
          onCleared: _clear,
        ),
        const SizedBox(height: TfSpacing.s3),
        if (searching && visible.isEmpty)
          TfEmptyState.noResults(
            title: l10n.kbdNoMatchTitle(_query.trim()),
            message: l10n.kbdNoMatchBody,
            clearLabel: l10n.kbdSearchClear,
            onClear: _clear,
          )
        else
          for (final e in visible.entries) ...[
            Padding(
              padding: const EdgeInsets.only(
                top: TfSpacing.s4,
                bottom: TfSpacing.s2,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  _groupTitle(l10n, e.key),
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
            for (final s in e.value) _Row(entry: s),
          ],
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry});

  final ShortcutEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Semantics(
      container: true,
      label: l10n.kbdRowSemantic(entry.description, entry.keysText),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(entry.description, style: theme.textTheme.bodyMedium),
            ),
            const SizedBox(width: TfSpacing.s4),
            Flexible(
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: TfSpacing.s2,
                runSpacing: TfSpacing.s2,
                children: [
                  for (final k in entry.keys)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: TfSpacing.s3,
                        vertical: TfSpacing.s1,
                      ),
                      decoration: BoxDecoration(
                        color: c.surfaceSubtle,
                        borderRadius: BorderRadius.circular(TfRadius.sm),
                        border: Border.all(color: c.borderInteractive),
                      ),
                      child: Text(
                        k,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The reference that is open on a navigator, if any. Keyed by the navigator
/// so a state that outlives its app (a test, a hot restart) cannot block the
/// next one.
final Expando<Future<void>> _showing = Expando<Future<void>>('shortcuts');

/// Opens the reference: a dialog on a computer, a sheet on a phone. Asking
/// again while it is open returns the open one instead of stacking another.
Future<void> showShortcutsReference(BuildContext context) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final open = _showing[navigator];
  if (open != null) return open;
  final l10n = context.l10n;
  final Future<void> shown;
  if (tfIsTouchPlatform(context)) {
    shown = showTfSheet<void>(
      context,
      title: l10n.kbdTitle,
      dismissLabel: l10n.kbdClose,
      builder: (_) => const Padding(
        padding: EdgeInsets.all(TfSpacing.s5),
        child: ShortcutsReferenceBody(),
      ),
    );
  } else {
    shown = showTfDialog<void>(
      context,
      barrierDismissible: true,
      barrierLabel: l10n.kbdClose,
      builder: (ctx) => TfDismissOnEscape(
        child: TfDialog(
          title: l10n.kbdTitle,
          maxWidth: 640,
          body: const ShortcutsReferenceBody(autofocusSearch: true),
          actions: [
            TfButton.secondary(
              label: l10n.kbdClose,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }
  final tracked = shown.whenComplete(() => _showing[navigator] = null);
  _showing[navigator] = tracked;
  return tracked;
}
