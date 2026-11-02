/// The palette's brain without any widgets: debounce, incremental groups,
/// isolation of a failing source, the type filter, empty-query sections,
/// selection and the no-results footer.
///
/// Runs under `testWidgets` only for its fake clock: `tester.pump(d)` moves
/// time, so the 80ms debounce and the sources' delays are exact.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/search/palette_controller.dart';
import 'package:tf_domain/tf_domain.dart';

class _Source implements SearchSource {
  _Source(this.kind, this.results, {this.delay = Duration.zero});

  @override
  final SearchKind kind;
  final List<SearchResult> results;
  final Duration delay;
  final List<String> queries = [];

  @override
  Future<List<SearchResult>> search(String query, {int limit = 20}) async {
    queries.add(query);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return results.take(limit).toList();
  }
}

class _Throwing implements SearchSource {
  @override
  SearchKind get kind => SearchKind.project;

  @override
  Future<List<SearchResult>> search(String query, {int limit = 20}) =>
      Future<List<SearchResult>>.error(StateError('boom'));
}

SearchResult _r(SearchKind kind, String id, String title) =>
    SearchResult(kind: kind, id: id, title: title);

Future<void> _wait(WidgetTester tester, [int ms = 100]) =>
    tester.pump(Duration(milliseconds: ms));

void main() {
  testWidgets('typing waits 80ms and asks every source once, latest text',
      (tester) async {
    final tasks = _Source(SearchKind.task, [_r(SearchKind.task, '1', 'Milk')]);
    final c = PaletteController(sources: [tasks]);
    addTearDown(c.dispose);
    c.setQuery('m');
    c.setQuery('mi');
    await _wait(tester, 79);
    expect(tasks.queries, isEmpty);
    await _wait(tester, 2);
    expect(tasks.queries, ['mi']);
    expect(c.entries.whereType<ResultEntry>().map((e) => e.result.title),
        ['Milk']);
  });

  testWidgets('groups arrive on their own: a slow source never blocks',
      (tester) async {
    final slow = _Source(SearchKind.task, [_r(SearchKind.task, '1', 'Milk')],
        delay: const Duration(seconds: 1));
    final fast = _Source(SearchKind.tag, [_r(SearchKind.tag, '2', 'milky')]);
    final c = PaletteController(sources: [slow, fast]);
    addTearDown(c.dispose);
    c.setQuery('milk');
    await _wait(tester);
    expect(c.loading, isTrue);
    expect(c.sections.map((s) => s.kind), [SearchKind.tag]);
    await _wait(tester, 2000);
    expect(c.loading, isFalse);
    // Sections keep the order of the sources, not the order of arrival.
    expect(c.sections.map((s) => s.kind), [SearchKind.task, SearchKind.tag]);
  });

  testWidgets('a throwing source degrades its own group only', (tester) async {
    final c = PaletteController(sources: [
      _Source(SearchKind.task, [_r(SearchKind.task, '1', 'Milk')]),
      _Throwing(),
    ]);
    addTearDown(c.dispose);
    c.setQuery('milk');
    await _wait(tester);
    expect(c.loading, isFalse);
    final failed = c.sections.singleWhere((s) => s.failed);
    expect(failed.kind, SearchKind.project);
    expect(failed.entries, isEmpty);
    expect(c.entries.whereType<ResultEntry>(), hasLength(1));
    expect(c.noResults, isFalse);
  });

  testWidgets('an older answer never overwrites a newer query', (tester) async {
    final source = _Source(SearchKind.task, [_r(SearchKind.task, '1', 'A')],
        delay: const Duration(milliseconds: 300));
    final c = PaletteController(sources: [source]);
    addTearDown(c.dispose);
    c.setQuery('a');
    await _wait(tester);
    c.setQuery('');
    await _wait(tester, 1000);
    expect(c.entries, isEmpty);
    expect(c.loading, isFalse);
  });

  testWidgets('the type filter asks only that source', (tester) async {
    final tasks = _Source(SearchKind.task, [_r(SearchKind.task, '1', 'Milk')]);
    final tags = _Source(SearchKind.tag, [_r(SearchKind.tag, '2', 'milk')]);
    final c = PaletteController(sources: [tasks, tags]);
    addTearDown(c.dispose);
    c.setFilter(SearchKind.tag);
    c.setQuery('milk');
    await _wait(tester);
    expect(tasks.queries, isEmpty);
    expect(tags.queries, ['milk']);
  });

  test('Tab cycles All, then each type, then back to All', () {
    final c = PaletteController(sources: [
      _Source(SearchKind.task, const []),
      _Source(SearchKind.tag, const []),
    ]);
    addTearDown(c.dispose);
    expect(c.filter, isNull);
    c.cycleFilter();
    expect(c.filter, SearchKind.task);
    c.cycleFilter();
    expect(c.filter, SearchKind.tag);
    c.cycleFilter();
    expect(c.filter, isNull);
    c.cycleFilter(back: true);
    expect(c.filter, SearchKind.tag);
  });

  test('an empty query shows suggested commands, recent searches and items',
      () {
    final c = PaletteController(sources: const []);
    addTearDown(c.dispose);
    c.setSuggested([_r(SearchKind.command, 'go-today', 'Go to Today')]);
    c.setRecents(
      searches: const ['quarterly report'],
      items: [_r(SearchKind.task, '9', 'Finalize report')],
    );
    expect(c.sections.map((s) => s.type), [
      PaletteSectionType.suggested,
      PaletteSectionType.recentSearches,
      PaletteSectionType.recentItems,
    ]);
    expect(c.entries, hasLength(3));
    expect(c.entries[1], isA<RecentSearchEntry>());
  });

  testWidgets('no results offers Create task; results offer show more',
      (tester) async {
    final c = PaletteController(sources: [_Source(SearchKind.task, const [])]);
    addTearDown(c.dispose);
    c.setQuery('zzz');
    await _wait(tester);
    expect(c.noResults, isTrue);
    expect(c.entries.single, isA<CreateEntry>());
    expect((c.entries.single as CreateEntry).title, 'zzz');

    final d = PaletteController(sources: [
      _Source(SearchKind.task, [_r(SearchKind.task, '1', 'Zzz')])
    ]);
    addTearDown(d.dispose);
    d.setQuery('zzz');
    await _wait(tester);
    expect(d.noResults, isFalse);
    expect(d.entries.last, isA<ShowAllEntry>());
  });

  testWidgets('a blank query is the empty state, not "no results"',
      (tester) async {
    final s = _Source(SearchKind.task, const []);
    final c = PaletteController(sources: [s]);
    addTearDown(c.dispose);
    c.setQuery('   ');
    await _wait(tester);
    expect(s.queries, isEmpty);
    expect(c.noResults, isFalse);
  });

  testWidgets('selection moves, wraps, and resets when results change',
      (tester) async {
    final c = PaletteController(sources: [
      _Source(SearchKind.task, [
        _r(SearchKind.task, '1', 'A'),
        _r(SearchKind.task, '2', 'B'),
      ]),
    ]);
    addTearDown(c.dispose);
    c.setQuery('x');
    await _wait(tester);
    expect(c.entries, hasLength(3)); // two results and show more
    expect(c.selectedIndex, 0);
    c.move(1);
    expect(c.selectedIndex, 1);
    c.move(1);
    c.move(1);
    expect(c.selectedIndex, 0, reason: 'wraps forward');
    c.move(-1);
    expect(c.selectedIndex, 2, reason: 'wraps back');
    c.setQuery('xy');
    await _wait(tester);
    expect(c.selectedIndex, 0);
  });

  testWidgets('the display limit caps a group and counts what is hidden',
      (tester) async {
    final many = [
      for (var i = 0; i < 10; i++) _r(SearchKind.task, '$i', 'T$i'),
    ];
    final c = PaletteController(
      sources: [_Source(SearchKind.task, many)],
      groupDisplayLimit: 6,
    );
    addTearDown(c.dispose);
    c.setQuery('t');
    await _wait(tester);
    expect(c.sections.single.entries, hasLength(6));
    expect(c.sections.single.hiddenCount, 4);
  });
}
