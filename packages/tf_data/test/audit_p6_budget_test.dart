/// P6 audit: budget copy-forward and inheritance at month and year boundaries.
/// Run under `TZ=Asia/Karachi` and `TZ=America/Los_Angeles` too: nothing in
/// the budget path may read the time zone.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

Money rs(int minor) => Money(minor, Currency.pkr);

void main() {
  late TaskFlowDatabase db;
  late Fixture f;
  late BudgetRepository budgets;
  late FinanceCategoryRepository categories;
  late TombstoneService tomb;

  setUp(() async {
    db = openTestDatabase();
    f = Fixture(db);
    await f.installDevice();
    tomb = TombstoneService(db, f.sync);
    budgets = BudgetRepository(db, f.sync, tomb);
    categories = FinanceCategoryRepository(db, f.sync, tomb);
  });
  tearDown(() => db.close());

  test('december copies into january of the next year, not into itself',
      () async {
    final food = await categories.create(name: 'Food', kind: 'expense');
    final dec = LocalMonth(2026, 12);
    await budgets.setLimit(
        categoryId: food.id, month: dec, limit: rs(5000), thresholdPercent: 70);
    expect(await budgets.copyForward(dec, dec.next), 1);
    final jan = await budgets.find(food.id, LocalMonth(2027, 1));
    expect(jan, isNotNull);
    expect((jan!.periodMonth, jan.limitMinor, jan.alertThresholdPct),
        ('2027-01', 5000, 70));
    // Copying again writes nothing (the row exists).
    expect(await budgets.copyForward(dec, dec.next), 0);
  });

  test('a month with no row inherits the most recent earlier one across years',
      () async {
    final food = await categories.create(name: 'Food', kind: 'expense');
    await budgets.setLimit(
        categoryId: food.id, month: LocalMonth(2025, 11), limit: rs(100));
    await budgets.setLimit(
        categoryId: food.id, month: LocalMonth(2026, 2), limit: rs(200));
    final jan27 = await budgets.effective(food.id, LocalMonth(2027, 1));
    expect(jan27!.limit.minorUnits, 200);
    expect(jan27.isInherited, isTrue);
    final dec25 = await budgets.effective(food.id, LocalMonth(2025, 12));
    expect(dec25!.limit.minorUnits, 100);
    // Before the first row there is no budget at all.
    expect(await budgets.effective(food.id, LocalMonth(2025, 10)), isNull);
  });

  test('copy-forward skips a deleted category and revives a removed row',
      () async {
    final a = await categories.create(name: 'A', kind: 'expense');
    final b = await categories.create(name: 'B', kind: 'expense');
    final m1 = LocalMonth(2026, 1);
    final m2 = LocalMonth(2026, 2);
    await budgets.setLimit(categoryId: a.id, month: m1, limit: rs(10));
    await budgets.setLimit(categoryId: b.id, month: m1, limit: rs(20));
    await budgets.setLimit(categoryId: b.id, month: m2, limit: rs(99));
    await budgets.remove(b.id, m2);
    await categories.delete(a.id);
    // `a` is deleted (its budget row went with it); `b` is revived from m1.
    expect(await budgets.copyForward(m1, m2), 1);
    expect((await budgets.find(b.id, m2))!.limitMinor, 20);
    expect(await budgets.find(a.id, m2), isNull);
  });

  test('copying a month onto itself is refused', () async {
    expect(() => budgets.copyForward(LocalMonth(2026, 1), LocalMonth(2026, 1)),
        throwsArgumentError);
  });
}
