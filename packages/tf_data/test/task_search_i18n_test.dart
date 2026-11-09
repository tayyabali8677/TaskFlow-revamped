/// P9-T05: task search and title sorting per language.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture f;
  late TaskRepository repo;

  setUp(() async {
    f = Fixture(openTestDatabase());
    await f.installDevice();
    repo = TaskRepository(f.db, f.sync, TombstoneService(f.db, f.sync));
  });
  tearDown(() => f.db.close());

  Future<List<String>> s(String q) async =>
      [for (final r in await repo.search(q)) r.title]..sort();

  test('Spanish: accents are optional on both sides', () async {
    await repo.create(title: 'Canción de cuna', notes: 'Mañana con el niño');
    await repo.create(title: 'Cancha de tenis');
    expect(await s('cancion'), ['Canción de cuna']);
    expect(await s('CANCIÓN'), ['Canción de cuna']);
    expect(await s('manana'), ['Canción de cuna']);
    expect(await s('nino'), ['Canción de cuna']);
    expect(await s('canc'), ['Cancha de tenis', 'Canción de cuna']);
  });

  test('Chinese substrings', () async {
    await repo.create(title: '购物清单', notes: '牛奶 鸡蛋 面包');
    await repo.create(title: '写周报');
    expect(await s('清单'), ['购物清单']);
    expect(await s('鸡蛋'), ['购物清单']);
    expect(await s('周'), ['写周报']);
    expect(await s('报告'), isEmpty);
  });

  test('Arabic: tashkeel, alef, teh marbuta and yeh are not decisive',
      () async {
    await repo.create(title: 'كِتَابٌ جديد');
    await repo.create(title: 'أحمد في المكتبة');
    expect(await s('كتاب'), ['كِتَابٌ جديد']);
    expect(await s('احمد'), ['أحمد في المكتبة']);
    expect(await s('المكتبه'), ['أحمد في المكتبة']);
    expect(await s('جدید'), ['كِتَابٌ جديد'], reason: 'Farsi yeh finds Arabic');
  });

  test('Urdu: kaf, heh and yeh variants', () async {
    await repo.create(title: 'ہماری کتابیں');
    expect(await s('كتابيں'), ['ہماری کتابیں']);
    expect(await s('هماری'), ['ہماری کتابیں']);
  });

  test('English search is unchanged: case, literals, ranking order', () async {
    await repo.create(title: 'Project plan');
    await repo.create(title: '100% done');
    await repo.create(title: 'a_b');
    expect(await s('PROJECT'), ['Project plan']);
    expect(await s('%'), ['100% done']);
    expect(await s('_'), ['a_b']);
    expect(await s('zzz'), isEmpty);
  });

  test('the list text filter folds too', () async {
    await repo.create(title: 'Canción de cuna');
    await repo.create(title: 'Other');
    final rows = await repo
        .watchSmartView(
          SmartView.all,
          today: LocalDate(2026, 11, 9),
          filter: const TaskFilter(text: 'cancion'),
        )
        .first;
    expect([for (final r in rows) r.title], ['Canción de cuna']);
  });

  test('by-title sort uses the collator of the repository', () async {
    final es = TaskRepository(
      f.db,
      f.sync,
      TombstoneService(f.db, f.sync),
      collator: TextCollator.forLanguage('es'),
    );
    for (final t in ['oso', 'ñu', 'nube', 'zorro']) {
      await es.create(title: t);
    }
    final rows = await es
        .watchSmartView(
          SmartView.all,
          today: LocalDate(2026, 11, 9),
          sort: const TaskSort(TaskSortField.title),
        )
        .first;
    expect([for (final r in rows) r.title], ['nube', 'ñu', 'oso', 'zorro']);
  });
}
