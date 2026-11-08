/// Adversarial audit of P5 note search: odd input must never throw, and
/// Unicode must match the way the person typed it.
library;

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
  late NoteSearchRepository search;
  late NoteSearchRepository scan;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = openTestDatabase();
    f = Fixture(db);
    await f.installDevice();
    tombstones = TombstoneService(db, f.sync);
    notes = NoteRepository(db, f.sync, tombstones);
    search = NoteSearchRepository(db, f.sync, tombstones);
    scan = NoteSearchRepository(db, f.sync, tombstones, forceScan: true);
  });
  tearDown(() => db.close());

  group('odd queries never throw', () {
    const queries = [
      '"',
      '""',
      '"""',
      'AND',
      'OR',
      'NOT',
      'NEAR(a b)',
      'NEAR/2',
      '*',
      'ab*',
      '(',
      ')',
      'alpha (beta',
      'alpha)',
      '-',
      '-alpha',
      'title:alpha',
      '^alpha',
      r'\',
      '%',
      '_',
      "'; DROP TABLE notes; --",
      'a\u0000b',
      'alpha\u0000',
    ];
    for (final q in queries) {
      test('query ${q.codeUnits.map((c) => c.toRadixString(16)).join('.')}',
          () async {
        await notes.create(title: 'alpha beta', body: doc('alpha beta gamma'));
        await search.search(q);
        await scan.search(q);
      });
    }

    test('a pasted paragraph (many terms) does not throw', () async {
      await notes.create(title: 'alpha', body: doc('word0 word1 gamma'));
      final long = [for (var i = 0; i < 3000; i++) 'word$i'].join(' ');
      await search.search(long);
      await scan.search(long);
    });

    test('a very long single term does not throw', () async {
      await notes.create(title: 'alpha', body: doc('gamma'));
      final one = 'x' * 200000;
      expect(await search.search(one), isEmpty);
    });
  });

  group('Unicode', () {
    test('a two character accented or Cyrillic term ignores case', () async {
      await notes.create(title: 'École', body: doc('texte'));
      await notes.create(title: 'Привет', body: doc('мир'));
      expect([for (final h in await search.search('é')) h.note.title],
          ['École'],
          reason: 'one character term, upper case in the title');
      expect([for (final h in await search.search('пр')) h.note.title],
          ['Привет']);
      expect([for (final h in await scan.search('пр')) h.note.title],
          ['Привет']);
    });

    test('Urdu, Arabic, CJK and emoji are found with sound highlights',
        () async {
      await notes.create(
          title: 'اردو', body: doc('یہ ایک نوٹ ہے جس میں اردو لکھا ہے'));
      await notes.create(
          title: 'عربي', body: doc('هذا اختبار للبحث في النص العربي'));
      await notes.create(title: 'cjk', body: doc('今日は晴れです。買い物に行きます'));
      await notes.create(title: 'emoji', body: doc('plan 😀🎉 party time 🎉 end'));
      for (final (q, expected) in [
        ('نوٹ', 'اردو'),
        ('اختبار', 'عربي'),
        ('買い物', 'cjk'),
        ('🎉', 'emoji'),
        ('party', 'emoji'),
      ]) {
        for (final repo in [search, scan]) {
          final hits = await repo.search(q);
          expect(hits.map((h) => h.note.title), contains(expected),
              reason: q);
          final h = hits.firstWhere((h) => h.note.title == expected);
          for (final (s, e) in h.highlights) {
            expect(s >= 0 && e <= h.snippet.length && s < e, isTrue);
            expect(h.snippet.substring(s, e).toLowerCase(), q.toLowerCase(),
                reason: 'highlight must cover the term, not a half emoji');
          }
          int count(bool Function(int) test) =>
              h.snippet.codeUnits.where(test).length;
          expect(count((u) => u >= 0xD800 && u <= 0xDBFF),
              count((u) => u >= 0xDC00 && u <= 0xDFFF),
              reason: 'no half surrogate pair in the snippet');
        }
      }
    });
  });
}
