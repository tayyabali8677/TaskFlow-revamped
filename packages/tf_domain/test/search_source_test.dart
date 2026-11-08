import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

class _FakeSource implements SearchSource {
  @override
  SearchKind get kind => SearchKind.task;

  @override
  Future<List<SearchResult>> search(String query, {int limit = 20}) async =>
      query.trim().isEmpty
      ? const []
      : [
          SearchResult(
            kind: kind,
            id: '1',
            title: query,
            subtitle: 's',
            score: 1,
          ),
        ].take(limit).toList();
}

void main() {
  test('a source can be implemented and results compare by value', () async {
    final source = _FakeSource();
    expect(await source.search('  '), isEmpty);
    final hit = (await source.search('milk')).single;
    expect(
      hit,
      const SearchResult(
        kind: SearchKind.task,
        id: '1',
        title: 'milk',
        subtitle: 's',
        score: 1,
      ),
    );
    expect(
      hit.hashCode,
      const SearchResult(
        kind: SearchKind.task,
        id: '1',
        title: 'milk',
        subtitle: 's',
        score: 1,
      ).hashCode,
    );
    expect(
      hit == const SearchResult(kind: SearchKind.tag, id: '1', title: 'milk'),
      isFalse,
    );
  });

  test('a completed task is not equal to an open one', () {
    const open = SearchResult(kind: SearchKind.task, id: '1', title: 'a');
    const done = SearchResult(
      kind: SearchKind.task,
      id: '1',
      title: 'a',
      completed: true,
    );
    expect(open == done, isFalse);
    expect(open.completed, isFalse);
  });
}
