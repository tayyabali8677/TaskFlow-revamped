/// Fills every backed-up table with random, constraint-respecting rows.
///
/// Schema-driven (column types and foreign keys come from SQLite itself), so a
/// table added later is covered with no change here. Rows the database
/// refuses (a unique index, a CHECK) are skipped; what matters is that what
/// lands is varied, includes tombstones and awkward values, and is valid.
library;

import 'dart:math';

import 'package:drift/drift.dart';
import 'package:tf_data/tf_data.dart';

Future<void> fillRandomly(
  TaskFlowDatabase db,
  Random rnd, {
  int rowsPerTable = 12,
}) async {
  final ids = <String, List<String>>{};
  var counter = 0;

  String text() {
    const pool = [
      '',
      'plain',
      "it's \"quoted\"",
      'line\nbreak\ttab',
      'emoji 😀 and 中文 and العربية',
      r'back\slash $blob',
      '  padded  ',
    ];
    return rnd.nextBool()
        ? pool[rnd.nextInt(pool.length)]
        : 'v${rnd.nextInt(1 << 30)}';
  }

  for (final table in backupTablesInInsertOrder()) {
    final cols =
        await db.customSelect('PRAGMA table_info(${quoteIdent(table)})').get();
    final fks = await db
        .customSelect('PRAGMA foreign_key_list(${quoteIdent(table)})')
        .get();
    final fkParent = {
      for (final f in fks) f.read<String>('from'): f.read<String>('table'),
    };
    final createSql = (await db.customSelect(
      'SELECT sql FROM sqlite_master WHERE name = ?',
      variables: [Variable<String>(table)],
    ).getSingle())
        .read<String>('sql');
    ids[table] = [];

    for (var i = 0; i < rowsPerTable; i++) {
      final values = <String, Object?>{};
      var skip = false;
      for (final c in cols) {
        final name = c.read<String>('name');
        final type = c.read<String>('type').toUpperCase();
        final notNull = c.read<int>('notnull') == 1;
        final isPk = c.read<int>('pk') > 0;
        counter++;

        if (fkParent.containsKey(name)) {
          final parents = ids[fkParent[name]] ?? const [];
          if (parents.isNotEmpty && (notNull || rnd.nextInt(3) > 0)) {
            values[name] = parents[rnd.nextInt(parents.length)];
          } else if (notNull) {
            skip = true;
          } else {
            values[name] = null;
          }
        } else if (name == 'deleted_at') {
          values[name] = rnd.nextInt(4) == 0 ? 1700000000000 + counter : null;
        } else if (createSql.contains('"$name" IN (0, 1)')) {
          // A drift bool column: INTEGER with a CHECK for 0 or 1.
          values[name] = rnd.nextInt(2);
        } else if (name == 'due_time_minute' ||
            name == 'scheduled_start_minute') {
          values[name] = rnd.nextInt(1440);
        } else if (table == 'energy_zones' && name == 'start_minute') {
          values[name] = rnd.nextInt(700);
        } else if (table == 'energy_zones' && name == 'end_minute') {
          values[name] = 720 + rnd.nextInt(720);
        } else if (table == 'focus_sessions' &&
            (name == 'planned_seconds' || name == 'actual_seconds')) {
          values[name] = rnd.nextInt(6000);
        } else if (table == 'focus_sessions' && name == 'started_at') {
          values[name] = 1700000000000 + rnd.nextInt(1 << 20);
        } else if (table == 'focus_sessions' && name == 'ended_at') {
          values[name] = (values['started_at']! as int) + rnd.nextInt(1 << 20);
        } else if (name == 'id' || isPk) {
          values[name] = 'id-$table-$counter';
        } else if (name == 'hlc') {
          values[name] =
              '${(1700000000000 + counter).toRadixString(16).padLeft(12, '0')}'
              '-${(counter % 65535).toRadixString(16).padLeft(4, '0')}-'
              '${rnd.nextInt(1 << 30).toRadixString(16).padLeft(16, '0')}';
        } else if (!notNull && rnd.nextInt(4) == 0) {
          values[name] = null;
        } else if (name == 'task_number' || name == 'name') {
          values[name] = '${text()}#$counter';
        } else if (type.contains('INT')) {
          values[name] = switch (rnd.nextInt(5)) {
            0 => 0,
            1 => -rnd.nextInt(1 << 30),
            2 => 1 << 62,
            3 => 1,
            _ => rnd.nextInt(1 << 31),
          };
        } else if (type.contains('REAL') || type.contains('DOUB')) {
          values[name] = switch (rnd.nextInt(4)) {
            0 => 5.0,
            1 => -0.5,
            2 => 1e21,
            _ => rnd.nextDouble() * 1000,
          };
        } else {
          values[name] = text();
        }
      }
      if (skip) continue;

      final names = values.keys.toList();
      try {
        await db.customInsert(
          'INSERT INTO ${quoteIdent(table)} '
          '(${names.map(quoteIdent).join(', ')}) '
          'VALUES (${List.filled(names.length, '?').join(', ')})',
          variables: [for (final n in names) Variable(values[n])],
        );
        final pk = cols.firstWhere((c) => c.read<int>('pk') > 0);
        ids[table]!.add(values[pk.read<String>('name')]! as String);
      } on Object {
        // Refused by a unique index or CHECK. Skip; others will land.
      }
    }
  }
}
