/// The palette's state, with no widgets and no database.
///
/// It owns what the user typed, the type filter, one slot per [SearchSource]
/// and the selection. Sources are asked independently once the user has paused
/// for [debounce]: each group fills in as its own answer arrives, a slow or
/// failing source never holds up or breaks another, and an answer to an older
/// query is dropped. The view listens and renders [sections]; keyboard and
/// pointer both drive [selectedIndex].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:tf_domain/tf_domain.dart';

/// Something the selection can rest on and Enter can act on.
sealed class PaletteEntry {
  const PaletteEntry();
}

/// A search result or a command.
final class ResultEntry extends PaletteEntry {
  const ResultEntry(this.result);
  final SearchResult result;
}

/// A past search, run again by Enter.
final class RecentSearchEntry extends PaletteEntry {
  const RecentSearchEntry(this.query);
  final String query;
}

/// "Create task" with the typed text as its title, offered when nothing matched.
final class CreateEntry extends PaletteEntry {
  const CreateEntry(this.title);
  final String title;
}

/// "Show more results": the full results route for [query].
final class ShowAllEntry extends PaletteEntry {
  const ShowAllEntry(this.query);
  final String query;
}

enum PaletteSectionType { suggested, recentSearches, recentItems, group }

/// A titled block of the list. For [PaletteSectionType.group], [kind] says
/// which source; a [failed] group has no entries and shows a notice instead.
final class PaletteSection {
  const PaletteSection({
    required this.type,
    required this.entries,
    this.kind,
    this.failed = false,
    this.hiddenCount = 0,
  });

  final PaletteSectionType type;
  final SearchKind? kind;
  final List<PaletteEntry> entries;
  final bool failed;

  /// Results fetched but not shown (over the display limit).
  final int hiddenCount;
}

class _Slot {
  List<SearchResult> items = const [];
  bool loading = false;
  bool failed = false;
}

class PaletteController extends ChangeNotifier {
  PaletteController({
    required this.sources,
    this.limit = 20,
    this.groupDisplayLimit,
    this.offerShowAll = true,
    this.debounce = const Duration(milliseconds: 80),
    String initialQuery = '',
  }) {
    _query = initialQuery;
    if (initialQuery.trim().isNotEmpty) _schedule();
  }

  final List<SearchSource> sources;

  /// Most results asked of one source.
  final int limit;

  /// Most results of one group shown (the rest count as hidden); null shows
  /// every fetched result, as the full results screen does.
  final int? groupDisplayLimit;

  /// Whether results end with "Show more results" (the overlay does, the
  /// full results screen is already that).
  final bool offerShowAll;
  final Duration debounce;

  String _query = '';
  SearchKind? _filter;
  Timer? _timer;
  int _generation = 0;
  final Map<SearchKind, _Slot> _slots = {};
  List<SearchResult> _suggested = const [];
  List<String> _recentSearches = const [];
  List<SearchResult> _recentItems = const [];
  int _selected = 0;
  bool _disposed = false;

  String get query => _query;
  SearchKind? get filter => _filter;

  /// The trimmed query; empty means the empty state.
  String get text => _query.trim();

  /// The filter choices in order: All (null), then one per source.
  List<SearchKind?> get filters => [null, for (final s in sources) s.kind];

  bool get loading => _slots.values.any((s) => s.loading) || _timer != null;

  /// A real query, every source answered, and nothing was found.
  bool get noResults =>
      text.isNotEmpty &&
      !loading &&
      _slots.isNotEmpty &&
      _slots.values.every((s) => s.items.isEmpty && !s.failed);

  void setQuery(String value) {
    if (value == _query) return;
    _query = value;
    _schedule();
  }

  void setFilter(SearchKind? kind) {
    if (kind == _filter) return;
    _filter = kind;
    _schedule(immediate: true);
  }

  /// Tab: the next type (All, then each type, then All again).
  void cycleFilter({bool back = false}) {
    final all = filters;
    final at = all.indexOf(_filter);
    setFilter(all[(at + (back ? -1 : 1)) % all.length]);
  }

  void setSuggested(List<SearchResult> commands) {
    _suggested = commands;
    _changed();
  }

  void setRecents({
    List<String> searches = const [],
    List<SearchResult> items = const [],
  }) {
    _recentSearches = searches;
    _recentItems = items;
    _changed();
  }

  /// Asks every source again for the same query, keeping the selection (after
  /// a result was changed from the palette, for example completed).
  void refresh() => _schedule(immediate: true, keepSelection: true);

  void _schedule({bool immediate = false, bool keepSelection = false}) {
    _timer?.cancel();
    _timer = null;
    _generation++;
    _slots.clear();
    if (!keepSelection) _selected = 0;
    if (text.isEmpty) {
      _changed();
      return;
    }
    final gen = _generation;
    final active = [
      for (final s in sources)
        if (_filter == null || _filter == s.kind) s,
    ];
    for (final s in active) {
      _slots[s.kind] = _Slot()..loading = true;
    }
    void run() {
      _timer = null;
      for (final source in active) {
        _ask(source, text, gen);
      }
      _changed();
    }

    if (immediate) {
      run();
    } else {
      _timer = Timer(debounce, run);
      _changed();
    }
  }

  Future<void> _ask(SearchSource source, String text, int gen) async {
    List<SearchResult>? found;
    var failed = false;
    try {
      found = await source.search(text, limit: limit);
    } on Object {
      // Isolated on purpose: this group shows a notice, nothing else changes.
      failed = true;
    }
    if (_disposed || gen != _generation) return;
    final slot = _slots[source.kind];
    if (slot == null) return;
    slot
      ..loading = false
      ..failed = failed
      ..items = found ?? const [];
    // New rows invalidate a selection the user has not moved yet only when it
    // would point past the end.
    final count = entries.length;
    if (_selected >= count) _selected = count == 0 ? 0 : count - 1;
    _changed();
  }

  bool _showKind(SearchKind kind) => _filter == null || _filter == kind;

  /// Everything on screen, grouped. Failed groups come with no entries.
  List<PaletteSection> get sections {
    if (text.isEmpty) {
      final suggested = [
        for (final r in _suggested)
          if (_showKind(r.kind)) ResultEntry(r),
      ];
      final items = [
        for (final r in _recentItems)
          if (_showKind(r.kind)) ResultEntry(r),
      ];
      return [
        if (suggested.isNotEmpty)
          PaletteSection(
            type: PaletteSectionType.suggested,
            entries: suggested,
          ),
        if (_filter == null && _recentSearches.isNotEmpty)
          PaletteSection(
            type: PaletteSectionType.recentSearches,
            entries: [for (final q in _recentSearches) RecentSearchEntry(q)],
          ),
        if (items.isNotEmpty)
          PaletteSection(type: PaletteSectionType.recentItems, entries: items),
      ];
    }
    final shown = <PaletteSection>[];
    for (final source in sources) {
      final slot = _slots[source.kind];
      if (slot == null) continue;
      if (slot.failed) {
        shown.add(PaletteSection(
          type: PaletteSectionType.group,
          kind: source.kind,
          entries: const [],
          failed: true,
        ));
        continue;
      }
      if (slot.items.isEmpty) continue;
      final cap = groupDisplayLimit;
      final visible = cap == null ? slot.items : slot.items.take(cap).toList();
      shown.add(PaletteSection(
        type: PaletteSectionType.group,
        kind: source.kind,
        entries: [for (final r in visible) ResultEntry(r)],
        hiddenCount: slot.items.length - visible.length,
      ));
    }
    return shown;
  }

  /// The rows the selection can land on, in display order: every section's
  /// entries, then the footer entry (Create task, or Show more results).
  List<PaletteEntry> get entries {
    final list = <PaletteEntry>[
      for (final section in sections) ...section.entries,
    ];
    if (text.isNotEmpty && !loading) {
      if (list.isEmpty) {
        list.add(CreateEntry(text));
      } else if (offerShowAll) {
        list.add(ShowAllEntry(text));
      }
    }
    return list;
  }

  int get selectedIndex {
    final count = entries.length;
    if (count == 0) return 0;
    return _selected.clamp(0, count - 1);
  }

  PaletteEntry? get selected {
    final list = entries;
    return list.isEmpty ? null : list[selectedIndex];
  }

  void move(int delta) {
    final count = entries.length;
    if (count == 0) return;
    _selected = (selectedIndex + delta) % count;
    if (_selected < 0) _selected += count;
    _changed();
  }

  void select(int index) {
    if (index == _selected) return;
    _selected = index;
    _changed();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
