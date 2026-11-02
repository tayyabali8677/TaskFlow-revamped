/// The palette's sources (tasks through `TaskRepository.search`, projects,
/// areas, tags, settings, commands) and its device-local history.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/l10n/gen/app_localizations_en.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/features/search/recents_store.dart';
import 'package:taskflow/src/features/search/search_registry.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

class _MemoryPrefs implements PreferenceStore {
  final Map<String, String> values = {};

  @override
  Future<String?> get(String key) async => values[key];

  @override
  Future<void> set(String key, String value) async => values[key] = value;

  @override
  Future<void> remove(String key) async => values.remove(key);
}

void main() {
  final l10n = AppLocalizationsEn();

  group('sources', () {
    testWidgets(
        'tasks reuse TaskRepository.search (ASCII case, Unicode folded)',
        (tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      await h.write(() async {
        final launch = await h.seed.project('Launch');
        await h.seed.task('Café menu', project: launch, dueInDays: 3);
        await h.seed.task('Pay rent', completed: true);
        await h.seed.task('Unrelated');
      });
      final source = TaskSearchSource(
        h.tasks,
        h.projects,
        l10n,
      );

      expect((await h.write(() => source.search('MENU'))).single.title,
          'Café menu');
      final cafe = await h.write(() => source.search('CAFÉ'));
      expect(cafe.single.title, 'Café menu');
      expect(cafe.single.kind, SearchKind.task);
      expect(cafe.single.subtitle, 'Launch · Due Nov 4');
      expect(cafe.single.completed, isFalse);

      final done = await h.write(() => source.search('rent'));
      expect(done.single.completed, isTrue);
      expect(done.single.subtitle, startsWith('Done'));

      expect(await h.write(() => source.search('   ')), isEmpty);
    });

    testWidgets('projects, areas and tags match folded names, best first',
        (tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      await h.write(() async {
        await h.seed.project('Website relaunch');
        await h.seed.project('Relay');
        await h.seed.area('Reliability');
        await h.seed.tag('Café');
      });
      final builders = defaultSearchSourceBuilders;
      final sources = [for (final b in builders) b(h.container, l10n)];
      SearchSource of(SearchKind kind) =>
          sources.firstWhere((s) => s.kind == kind);

      final projects =
          await h.write(() => of(SearchKind.project).search('rel'));
      // Prefix match ranks above "contains".
      expect(projects.map((r) => r.title), ['Relay', 'Website relaunch']);
      final areas = await h.write(() => of(SearchKind.area).search('RELI'));
      expect(areas.single.title, 'Reliability');
      final tags = await h.write(() => of(SearchKind.tag).search('cafe'));
      expect(tags.single.title, 'Café');
      expect(await h.write(() => of(SearchKind.tag).search('zzz')), isEmpty);
    });

    testWidgets('the settings entry is found by its keywords and opens a path',
        (tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      final source = defaultSearchSourceBuilders
          .map((b) => b(h.container, l10n))
          .firstWhere((s) => s.kind == SearchKind.setting);
      final hit = (await source.search('backup')).single;
      expect(hit.id, '/settings/data-backup');
      expect(hit.title, 'Data and backup');
    });

    testWidgets('commands match on title and keywords; suggestions are listed',
        (tester) async {
      final source = CommandSource(phase1PaletteCommands(l10n));
      expect((await source.search('go to to')).first.id, 'go-today');
      expect((await source.search('dark')).single.id, 'toggle-theme');
      expect((await source.search('NEW')).first.id, 'create-task');
      expect(await source.search(''), isEmpty);
      expect(
        source.suggested(suggestedCommandIds).map((r) => r.id),
        suggestedCommandIds,
      );
    });

    testWidgets('Start focus and Add transaction are not registered yet',
        (tester) async {
      final titles = [for (final c in phase1PaletteCommands(l10n)) c.title];
      expect(titles.where((t) => t.contains('focus')), isEmpty);
      expect(titles.where((t) => t.contains('transaction')), isEmpty);
    });

    testWidgets('10,000 tasks: a search returns at most 20 and stays quick',
        (tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      final sync = h.container.read(syncContextProvider).requireValue;
      await tester.runAsync(() => h.db.batch((b) {
            for (var i = 0; i < 10000; i++) {
              final stamp = sync.stamp();
              b.insert(
                h.db.tasks,
                TasksCompanion.insert(
                  id: Uuid.v7(at: testNow.subtract(const Duration(days: 5)))
                      .toString(),
                  hlc: stamp.hlcSql,
                  updatedAt: stamp.updatedAt,
                  lastDeviceId: stamp.deviceSql,
                  taskNumber: 'Z-$i',
                  title: 'task $i',
                  status: TaskStatus.notStarted,
                  priority: Priority.medium,
                  position: Value(i),
                ),
              );
            }
          }));
      final source = TaskSearchSource(h.tasks, h.projects, l10n);

      // Best of three, as the master plan asks of every timing test.
      var best = const Duration(days: 1);
      List<SearchResult> hits = const [];
      for (var run = 0; run < 3; run++) {
        final sw = Stopwatch()..start();
        hits = (await tester.runAsync(() => source.search('task 99')))!;
        sw.stop();
        if (sw.elapsed < best) best = sw.elapsed;
      }
      expect(hits, hasLength(20));
      expect(best, lessThan(const Duration(seconds: 3)));
    });
  });

  group('recents', () {
    test('searches: newest first, the same words in any case move up, capped',
        () async {
      final store = RecentsStore(_MemoryPrefs());
      for (var i = 0; i < 10; i++) {
        await store.addSearch('query $i');
      }
      await store.addSearch('QUERY 5');
      await store.addSearch('   ');
      final list = await store.searches();
      expect(list.first, 'QUERY 5');
      expect(list, hasLength(maxRecentSearches));
      expect(list.where((q) => q.toLowerCase() == 'query 5'), hasLength(1));
      await store.clearSearches();
      expect(await store.searches(), isEmpty);
    });

    test('items: newest first, no duplicates, commands are not remembered',
        () async {
      final store = RecentsStore(_MemoryPrefs());
      await store.addItem(
          const SearchResult(kind: SearchKind.task, id: '1', title: 'One'));
      await store.addItem(
          const SearchResult(kind: SearchKind.tag, id: '1', title: 'Tag'));
      await store.addItem(
          const SearchResult(kind: SearchKind.task, id: '1', title: 'One'));
      await store.addItem(const SearchResult(
          kind: SearchKind.command, id: 'go-today', title: 'Go'));
      final items = await store.items();
      expect(items.map((r) => (r.kind, r.id)),
          [(SearchKind.task, '1'), (SearchKind.tag, '1')]);
    });

    test('a damaged value reads as empty and is overwritten by the next write',
        () async {
      final prefs = _MemoryPrefs()
        ..values[recentSearchesKey] = '{not json'
        ..values[recentItemsKey] = '[{"k":"nope","i":1}]';
      final store = RecentsStore(prefs);
      expect(await store.searches(), isEmpty);
      expect(await store.items(), isEmpty);
      await store.addSearch('fresh');
      expect(await store.searches(), ['fresh']);
    });

    testWidgets('they live in device_preferences, so they survive a new store',
        (tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      final first = await tester.runAsync(
        () => h.container.read(recentsStoreProvider.future),
      );
      await tester.runAsync(() => first!.addSearch('quarterly report'));
      final prefs = await tester.runAsync(
        () => h.container.read(preferenceStoreProvider.future),
      );
      final again = RecentsStore(prefs!);
      expect(await tester.runAsync(again.searches), ['quarterly report']);
    });
  });
}
