/// Property: for random database contents, backup -> restore is identity.
library;

import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import 'support/fixture.dart';
import 'support/random_db.dart';

void main() {
  for (var seed = 0; seed < 25; seed++) {
    test('random contents survive backup and restore (seed $seed)', () async {
      final rnd = Random(seed);
      final source = openTestDatabase();
      final target = openTestDatabase();
      addTearDown(source.close);
      addTearDown(target.close);

      await fillRandomly(source, rnd, rowsPerTable: 1 + rnd.nextInt(30));
      // Pre-existing junk in the target must not survive.
      await fillRandomly(target, Random(seed + 1000), rowsPerTable: 5);

      final bytes = await BackupService(source, appVersion: 'p').createBackup();
      await BackupService(target, appVersion: 'p').restore(bytes);

      final a = await source.dumpAll();
      final b = await target.dumpAll();
      expect(canonicalJson(b), canonicalJson(a));
      // Every registry table, not just the ones that happened to fill.
      expect(a.keys.toSet(), b.keys.toSet());
      expect(await target.foreignKeyViolations(), isEmpty);
    });
  }

  test('an empty database round-trips', () async {
    final source = openTestDatabase();
    final target = openTestDatabase();
    addTearDown(source.close);
    addTearDown(target.close);
    await fillRandomly(target, Random(1), rowsPerTable: 3);
    await BackupService(target, appVersion: 'p').restore(
      await BackupService(source, appVersion: 'p').createBackup(),
    );
    for (final rows in (await target.dumpAll()).values) {
      expect(rows, isEmpty);
    }
  });
}
