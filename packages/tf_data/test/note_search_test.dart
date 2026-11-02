/// P5-T12: searching notes, on the FTS5 index and on the scanning fallback.
library;

import 'dart:math';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

String doc(String text) => deltaFromPlainText(text);

void main() {
  late TaskFlowDatabase db;
  late Fixture f;
  late TombstoneService tombstones;
  late NoteRepository notes;
  late NoteFolderRepository folders;
  late TagRepository tags;
  late NoteSearchRepository search;
  late NoteSearchRepository scan;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = openTestDatabase();
    f = Fixture(db);
    await f.installDevice();
    tombstones = TombstoneService(db, f.sync);
    notes = NoteRepository(db, f.sync, tombstones);
    folders = NoteFolderRepository(db, f.sync, tombstones);
    tags = TagRepository(db, f.sync, tombstones);
    search = NoteSearchRepository(db, f.sync, tombstones);
    scan = NoteSearchRepository(db, f.sync, tombstones, forceScan: true);
  });
  tearDown(() => db.close());

  Future<List<String>> titles(String q,
          {NoteSearchRepository? repo,
          String? folderId,
          String? tagId,
          bool sub = false}) async =>
      [
        for (final h in await (repo ?? search).search(q,
            folderId: folderId, tagId: tagId, includeSubfolders: sub))
          h.note.title,
      ];

  test('FTS5 is compiled into this SQLite build', () async {
    expect(await NoteIndexer(db).ftsAvailable, isTrue);
  });

  group('matching', () {
    setUp(() async {
      await notes.create(
          title: 'Project plan', body: doc('Milestones and the budget'));
      await notes.create(
          title: 'Groceries', body: doc('Milk, eggs and project snacks'));
      await notes.create(
          title: 'Reading list', body: doc('Deep Work by Cal Newport'));
    });

    test('a term matches any part of a title or a body, any case', () async {
      expect(
          await titles('proj'), unorderedEquals(['Project plan', 'Groceries']));
      expect(await titles('PROJECT'),
          unorderedEquals(['Project plan', 'Groceries']));
      expect(await titles('deep work'), ['Reading list'],
          reason: 'every term must match');
      expect(await titles('newport'), ['Reading list']);
      expect(await titles('milestones budget'), ['Project plan'],
          reason: 'terms may be anywhere in the note');
      expect(await titles('milk project'), ['Groceries']);
      expect(await titles('zebra'), isEmpty);
    });

    test('a blank query returns nothing, a limit is honoured', () async {
      expect(await search.search(''), isEmpty);
      expect(await search.search('   '), isEmpty);
      expect(await search.search('proj', limit: 1), hasLength(1));
      expect(await search.search('proj', limit: 0), isEmpty);
    });

    test('a title hit outranks a body hit', () async {
      expect((await titles('project')).first, 'Project plan');
      final hits = await search.search('project');
      expect(hits.first.inTitle, isTrue);
      expect(hits.last.inTitle, isFalse);
      expect(hits.first.score, greaterThan(hits.last.score));
    });

    test('among body hits the more relevant note comes first', () async {
      await notes.create(
          title: 'Many', body: doc('alpha alpha alpha alpha beta'));
      await notes.create(
          title: 'One',
          body: doc('alpha ${List.filled(60, 'filler').join(' ')}'));
      expect(await titles('alpha'), ['Many', 'One']);
    });

    test('one and two character terms are answered too', () async {
      await notes.create(title: 'Ox', body: doc('qz in the body'));
      expect(await titles('qz'), ['Ox']);
      expect(await titles('ox'), ['Ox']);
      expect(await titles('q'), ['Ox']);
      expect(await titles('qz body'), ['Ox'], reason: 'short and long mixed');
      expect(await titles('qz nonsense'), isEmpty);
    });

    test('characters that mean something to FTS or LIKE are plain text',
        () async {
      await notes.create(
          title: 'Odd',
          body: doc('100% sure; snake_case "quoted" NEAR(x) a-b *star*'));
      for (final q in [
        '100%',
        'snake_case',
        '"quoted"',
        'near(x)',
        'a-b',
        '*star*',
        'quo"ted',
        'OR',
        'AND NOT',
        "it's",
        r'back\slash',
      ]) {
        // None may throw; the ones that are in the body must find it.
        final r = await titles(q);
        if (const ['100%', 'snake_case', '"quoted"', 'near(x)', 'a-b', '*star*']
            .contains(q)) {
          expect(r, ['Odd'], reason: q);
        }
      }
      expect(await titles('a_b'), isEmpty, reason: '_ is not a wildcard');
      expect(await titles('1%0'), isEmpty, reason: '% is not a wildcard');
    });

    test('Chinese, Japanese and Arabic text is found by any part of it',
        () async {
      await notes.create(title: '购物清单', body: doc('牛奶 鸡蛋 面包'));
      await notes.create(title: 'ノート', body: doc('日本語のテストです'));
      await notes.create(title: 'مرحبا', body: doc('كتاب القراءة اليومي'));
      expect(await titles('清单'), ['购物清单'], reason: 'two characters');
      expect(await titles('购物清'), ['购物清单'], reason: 'three characters');
      expect(await titles('鸡蛋'), ['购物清单']);
      expect(await titles('本語の'), ['ノート']);
      expect(await titles('テスト'), ['ノート']);
      expect(await titles('القراءة'), ['مرحبا']);
      expect(await titles('كتاب'), ['مرحبا']);
      expect(await titles('日本語 テスト'), ['ノート']);
    });

    test('accented and non-Latin case folds', () async {
      await notes.create(title: 'Café Münster', body: doc('Ünïcode ÅNGSTRÖM'));
      expect(await titles('café'), ['Café Münster']);
      expect(await titles('CAFÉ'), ['Café Münster']);
      expect(await titles('münster'), ['Café Münster']);
      expect(await titles('ångström'), ['Café Münster']);
    });

    test(
        'headings, lists and checklists are searchable text, link targets '
        'are not', () async {
      await notes.create(
        title: 'Rich',
        body:
            '[{"insert":"Big heading"},{"insert":"\\n","attributes":{"header":1}},'
            '{"insert":"buy oat milk"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
            '{"insert":"see "},{"insert":"link text","attributes":{"link":"https://example.com/secretpath"}},'
            '{"insert":"\\n"}]',
      );
      expect(await titles('big heading'), ['Rich']);
      expect(await titles('oat milk'), ['Rich']);
      expect(await titles('link text'), ['Rich']);
      expect(await titles('secretpath'), isEmpty);
      expect(await titles('insert'), isEmpty, reason: 'no JSON keys indexed');
      expect(await titles('unchecked'), isEmpty);
    });
  });

  group('snippets', () {
    test('a window around the first match with ranges to highlight', () async {
      final text =
          '${'lead in text ' * 12}the Needle sits here and Needle again${' tail' * 30}';
      await notes.create(title: 'S', body: doc(text));
      final hit = (await search.search('needle')).single;
      expect(hit.snippet, startsWith('…'));
      expect(hit.snippet, endsWith('…'));
      expect(hit.snippet.length, lessThan(130));
      expect(hit.highlights, isNotEmpty);
      for (final (s, e) in hit.highlights) {
        expect(hit.snippet.substring(s, e).toLowerCase(), 'needle');
      }
      expect(hit.highlights, hasLength(2));
    });

    test('a title-only match shows the start of the note', () async {
      await notes.create(title: 'Quarterly', body: doc('opening words here'));
      final hit = (await search.search('quarterly')).single;
      expect(hit.inTitle, isTrue);
      expect(hit.snippet, 'opening words here');
      expect(hit.highlights, isEmpty);
    });

    test('a window never splits an emoji', () async {
      await notes.create(
          title: 'E', body: doc('${'😀' * 40} target ${'😀' * 60}'));
      final hit = (await search.search('target')).single;
      expect(hit.snippet.codeUnits.every((u) => u != 0xFFFD), isTrue);
      // Decoding and re-encoding is lossless only when no pair was cut.
      expect(String.fromCharCodes(hit.snippet.runes.toList()), hit.snippet);
      expect(hit.snippet.runes.every((r) => r != 0xFFFD), isTrue);
    });
  });

  group('consistency with soft deletes, restores and remote applies', () {
    test('a deleted note disappears, a restored one comes back', () async {
      final a = await notes.create(title: 'Findme', body: doc('gone soon'));
      expect(await titles('findme'), ['Findme']);
      final r = await notes.delete(a.id);
      expect(await titles('findme'), isEmpty);
      expect(await titles('gone soon'), isEmpty);
      await notes.restore(a.id, expectedHlc: r.deleteHlc!);
      expect(await titles('findme'), ['Findme']);
    });

    test('a stale index entry of a deleted note is never returned', () async {
      final a = await notes.create(title: 'Ghost', body: doc('haunting'));
      // What a remote tombstone looks like before the index has caught up.
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE notes SET deleted_at = 1, hlc = ? WHERE id = ?',
          ['f' * 34, a.id]));
      expect(
          await db
              .customSelect('SELECT COUNT(*) AS n FROM notes_fts')
              .getSingle()
              .then((r) => r.read<int>('n')),
          1,
          reason: 'the entry is still there');
      expect(await titles('ghost'), isEmpty);
      expect(await titles('haunting'), isEmpty);
      expect(await titles('ghost', repo: scan), isEmpty);
    });

    test('a remote edit is found once the indexes are repaired', () async {
      final a = await notes.create(title: 'Doc', body: doc('old words'));
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE notes SET body = ?, hlc = ? WHERE id = ?',
          [doc('new words'), 'f' * 34, a.id]));
      expect(await titles('new words'), isEmpty);
      await NoteIndexer(db).reindexIds([a.id]);
      expect(await titles('new words'), ['Doc']);
      expect(await titles('old words'), isEmpty);
    });

    test('a rename is found by its new title only', () async {
      final a = await notes.create(title: 'Before', body: doc('x'));
      await notes.setMeta(a.id, title: const Value('After'));
      expect(await titles('before'), isEmpty);
      expect(await titles('after'), ['After']);
    });
  });

  group('scopes', () {
    test('by folder, subfolders and tag', () async {
      final top = await folders.create(name: 'Top');
      final sub = await folders.create(name: 'Sub', parentId: top.id);
      final tag = await tags.create(name: 'idea');
      final root = await notes.create(title: 'Root one', body: doc('shared'));
      final inTop = await notes.create(
          title: 'Top one', body: doc('shared'), folderId: top.id);
      final inSub = await notes.create(
          title: 'Sub one', body: doc('shared'), folderId: sub.id);
      await notes.addTag(inSub.id, tag.id);

      expect(await titles('shared'),
          unorderedEquals(['Root one', 'Top one', 'Sub one']));
      expect(await titles('shared', folderId: top.id), ['Top one']);
      expect(await titles('shared', folderId: top.id, sub: true),
          unorderedEquals(['Top one', 'Sub one']));
      expect(await titles('shared', tagId: tag.id), ['Sub one']);
      expect(await titles('shared', folderId: 'nope'), isEmpty);
      await folders.delete(top.id);
      expect(await titles('shared', folderId: top.id), isEmpty,
          reason: 'a deleted folder has no notes');
      expect(root.id, isNotEmpty);
      expect(inTop.id, isNotEmpty);
    });
  });

  group('the scanning fallback agrees with the index', () {
    test('same notes for a spread of queries', () async {
      final r = Random(7);
      const words = [
        'alpha',
        'beta',
        'gamma',
        'delta',
        'epsilon',
        'zeta',
        'eta',
        'theta',
        'iota',
        'kappa',
        'lambda',
        'mu',
        'nu',
        'xi',
        'omicron',
        'pi',
      ];
      for (var i = 0; i < 60; i++) {
        await notes.create(
          title:
              '${words[r.nextInt(words.length)]} ${words[r.nextInt(words.length)]}',
          body: doc(List.generate(8, (_) => words[r.nextInt(words.length)])
              .join(' ')),
        );
      }
      await notes.create(title: '日本語', body: doc('テスト 購物'));
      for (final q in [
        'alpha',
        'alp',
        'beta gamma',
        'mu',
        'pi xi',
        'omicron',
        'ZETA',
        'eta theta',
        'zzz',
        'テスト',
        '購物',
        '日本',
        'a',
      ]) {
        final viaIndex = {
          for (final h in await search.search(q, limit: 1000)) h.note.id
        };
        final viaScan = {
          for (final h in await scan.search(q, limit: 1000)) h.note.id
        };
        expect(viaScan, viaIndex, reason: 'query "$q"');
      }
    });
  });

  group('link picker', () {
    test('prefix matches first, then contains, never the excluded note',
        () async {
      f.clock.advance(const Duration(minutes: 1));
      final a = await notes.create(title: 'My plan');
      f.clock.advance(const Duration(minutes: 1));
      final b = await notes.create(title: 'Plan B');
      f.clock.advance(const Duration(minutes: 1));
      await notes.create(title: 'Other');
      final c = await notes.create(title: 'Planning notes');
      Future<List<String>> pick(String q, {String? exclude}) async => [
            for (final n in await search.pickByTitle(q, excludeId: exclude))
              n.id,
          ];
      expect((await pick('plan')).toSet(), {a.id, b.id, c.id});
      expect((await pick('plan')).take(2).toSet(), {b.id, c.id},
          reason: 'the two that start with it come before "My plan"');
      expect(await pick('plan', exclude: b.id), isNot(contains(b.id)));
      expect((await search.pickByTitle('')).length, 4,
          reason: 'blank: most recent first');
      expect(await pick('100%_'), isEmpty);
    });
  });

  group('performance', () {
    test('a 5,000-note database answers in well under 200 ms', () async {
      final r = Random(3);
      const words = [
        'project',
        'meeting',
        'budget',
        'travel',
        'recipe',
        'garden',
        'invoice',
        'reading',
        'workout',
        'planning',
        'research',
        'design',
        'review',
        'summary',
        'checklist',
        'draft',
        'archive',
        'idea',
      ];
      String sentence(int n) =>
          List.generate(n, (_) => words[r.nextInt(words.length)]).join(' ');
      await db.withCaptureSuspended(() async {
        await db.batch((b) {
          for (var i = 0; i < 5000; i++) {
            final body = deltaFromPlainText('${sentence(60)} unique$i');
            b.customStatement(
              'INSERT INTO notes (id, hlc, updated_at, last_device_id, title, '
              'body, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
              [
                'n$i',
                '${(1700000000000 + i).toRadixString(16).padLeft(12, '0')}-0000-'
                    '${'a' * 16}',
                1700000000000 + i,
                'dev',
                sentence(3),
                body,
                1700000000000,
              ],
            );
          }
        });
      });
      await NoteIndexer(db).rebuildAll();
      expect(await NoteIndexer(db).isConsistent(), isTrue);

      Future<int> best(String q) async {
        var fastest = 1 << 30;
        for (var i = 0; i < 5; i++) {
          final sw = Stopwatch()..start();
          await search.search(q, limit: 50);
          fastest = min(fastest, sw.elapsedMilliseconds);
        }
        return fastest;
      }

      expect(await best('budget'), lessThan(200));
      expect(await best('project meeting'), lessThan(200));
      expect(await best('unique4242'), lessThan(200));
      expect(await best('zq'), lessThan(200), reason: 'the two-character path');
      expect((await search.search('unique4242')).single.note.id, 'n4242');
    }, timeout: const Timeout(Duration(seconds: 120)));
  });
}
