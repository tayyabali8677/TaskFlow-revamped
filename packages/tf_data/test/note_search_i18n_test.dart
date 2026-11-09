/// P9-T05: notes search per language (index and query side normalisation).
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
  late NoteRepository notes;
  late NoteSearchRepository search;
  late NoteSearchRepository scan;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = openTestDatabase();
    f = Fixture(db);
    await f.installDevice();
    final tombstones = TombstoneService(db, f.sync);
    notes = NoteRepository(db, f.sync, tombstones);
    search = NoteSearchRepository(db, f.sync, tombstones);
    scan = NoteSearchRepository(db, f.sync, tombstones, forceScan: true);
  });
  tearDown(() => db.close());

  Future<List<String>> titles(String q, NoteSearchRepository repo) async => [
        for (final h in await repo.search(q)) h.note.title,
      ]..sort();

  Future<void> expectBoth(String q, List<String> want) async {
    final w = [...want]..sort();
    expect(await titles(q, search), w, reason: 'indexed: $q');
    expect(await titles(q, scan), w, reason: 'scan: $q');
  }

  test('FTS is the path under test', () async {
    expect(await NoteIndexer(db).ftsAvailable, isTrue);
  });

  test('Chinese substrings of 1, 2 and 3+ characters', () async {
    await notes.create(title: '购物清单', body: doc('牛奶 鸡蛋 面包 和一些水果'));
    await expectBoth('清单', ['购物清单']);
    await expectBoth('水果', ['购物清单']);
    await expectBoth('鸡蛋面', []); // spans a space
    await expectBoth('和一些', ['购物清单']);
    await expectBoth('蛋', ['购物清单']);
  });

  test('Arabic tashkeel is ignored on both sides', () async {
    await notes.create(
      title: 'كِتَابٌ',
      body: doc('مَرْحَباً بِكُمْ فِي الْمَكْتَبَةِ'),
    );
    await notes.create(title: 'plain', body: doc('كتاب القراءة'));
    await expectBoth('كتاب', ['كِتَابٌ', 'plain']);
    await expectBoth('كِتَاب', ['كِتَابٌ', 'plain']);
    await expectBoth('مرحبا', ['كِتَابٌ']);
    await expectBoth('المكتبة', ['كِتَابٌ']);
    await expectBoth('المكتبه', ['كِتَابٌ']); // teh marbuta and heh
  });

  test('Urdu and Arabic yeh and kaf variants match each other', () async {
    await notes.create(
      title: 'ہماری کتاب',
      body: doc('پاکستان میں بہت اچھی کتابیں ہیں'),
    );
    await notes.create(title: 'عربي', body: doc('الكتاب مفيد جدا'));
    await expectBoth('كتاب', ['عربي', 'ہماری کتاب']);
    await expectBoth('عربی', ['عربي']); // Farsi yeh vs Arabic yeh
    await expectBoth('اچھي', ['ہماری کتاب']); // Arabic yeh in an Urdu word
    await expectBoth('اچھی', ['ہماری کتاب']);
  });

  test('Spanish accents fold both ways', () async {
    await notes.create(
      title: 'Canción de cuna',
      body: doc('El niño duerme; más tarde, mañana'),
    );
    await expectBoth('cancion', ['Canción de cuna']);
    await expectBoth('canción', ['Canción de cuna']);
    await expectBoth('NINO', ['Canción de cuna']);
    await expectBoth('mañana', ['Canción de cuna']);
    await expectBoth('manana', ['Canción de cuna']);
    await expectBoth('mas', ['Canción de cuna']);
  });

  test('snippet highlights point at the original text', () async {
    await notes.create(title: 'x', body: doc('El niño duerme en la canción'));
    for (final repo in [search, scan]) {
      final h = (await repo.search('cancion')).single;
      final (s, e) = h.highlights.single;
      expect(h.snippet.substring(s, e), 'canción');
    }
  });
}
