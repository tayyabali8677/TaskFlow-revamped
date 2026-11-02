import 'package:test/test.dart';
import 'package:tf_sync/tf_sync.dart';

import 'support/builders.dart';

TableDescriptor t(
  String name, {
  SyncClass cls = SyncClass.fieldLevelLww,
  List<String> columns = const ['a'],
  List<String> longText = const [],
  List<String> immutable = const [],
  List<String> parents = const [],
  List<String>? naturalKey,
  Map<String, String> cascadeFrom = const {},
  bool enabled = true,
}) =>
    TableDescriptor(
      name: name,
      syncClass: cls,
      columns: columns,
      longTextColumns: longText,
      immutableColumns: immutable,
      parents: parents,
      naturalKey: naturalKey,
      cascadeFrom: cascadeFrom,
      enabled: enabled,
    );

void main() {
  group('TableDescriptor validation', () {
    test('accepts a well formed table', () {
      final d = t('tasks', columns: ['title', 'notes'], longText: ['notes']);
      expect(d.hasColumn('title'), isTrue);
      expect(d.isLongText('notes'), isTrue);
      expect(d.isImmutable('title'), isFalse);
    });

    test('derived and localOnly tables cannot be enabled', () {
      expect(
        () => t('streaks', cls: SyncClass.derived),
        throwsA(isA<DescriptorException>()),
      );
      expect(
        () => t('device', cls: SyncClass.localOnly),
        throwsA(isA<DescriptorException>()),
      );
      // Disabled is fine: it documents that the table exists and never ships.
      expect(
        t('device', cls: SyncClass.localOnly, enabled: false).enabled,
        isFalse,
      );
    });

    test('rejects bad names', () {
      for (final n in ['', 'Tasks', '1tasks', 'a-b', 'a b']) {
        expect(() => t(n), throwsA(isA<DescriptorException>()), reason: n);
      }
      expect(
        () => t('x', columns: ['Bad']),
        throwsA(isA<DescriptorException>()),
      );
    });

    test('rejects reserved and duplicate columns', () {
      for (final c in [
        'id',
        'hlc',
        'deleted_at',
        'updated_at',
        'last_device_id'
      ]) {
        expect(
          () => t('x', columns: [c]),
          throwsA(isA<DescriptorException>()),
          reason: c,
        );
      }
      expect(
        () => t('x', columns: ['a', 'a']),
        throwsA(isA<DescriptorException>()),
      );
    });

    test('long text and immutable columns must be real columns', () {
      expect(
        () => t('x', longText: ['nope']),
        throwsA(isA<DescriptorException>()),
      );
      expect(
        () => t('x', cls: SyncClass.appendOnly, immutable: ['nope']),
        throwsA(isA<DescriptorException>()),
      );
    });

    test('immutable columns belong to append-only tables only', () {
      expect(
        () => t('x', immutable: ['a']),
        throwsA(isA<DescriptorException>()),
      );
      expect(
        t('x', cls: SyncClass.appendOnly, immutable: ['a']).isImmutable('a'),
        isTrue,
      );
    });

    test('a column cannot be both long text and immutable', () {
      expect(
        () => t(
          'x',
          cls: SyncClass.appendOnly,
          longText: ['a'],
          immutable: ['a'],
        ),
        throwsA(isA<DescriptorException>()),
      );
    });

    test('a longText class table must name its long text columns', () {
      expect(
        () => t('notes', cls: SyncClass.longText),
        throwsA(isA<DescriptorException>()),
      );
      expect(
        t('notes', cls: SyncClass.longText, longText: ['a']).enabled,
        isTrue,
      );
    });

    test('natural key columns must exist and be non-empty', () {
      expect(
        () => t('x', naturalKey: ['nope']),
        throwsA(isA<DescriptorException>()),
      );
      expect(
        () => t('x', naturalKey: const []),
        throwsA(isA<DescriptorException>()),
      );
      expect(t('x', naturalKey: ['a']).naturalKey, ['a']);
    });

    test('cascade columns must be columns and parents must be listed', () {
      expect(
        () => t('x', parents: ['p'], cascadeFrom: {'nope': 'p'}),
        throwsA(isA<DescriptorException>()),
      );
      expect(
        () => t('x', cascadeFrom: {'a': 'p'}),
        throwsA(isA<DescriptorException>()),
      );
      expect(t('x', parents: ['p'], cascadeFrom: {'a': 'p'}).cascadeFrom, {
        'a': 'p',
      });
    });

    test('lists are copied and unmodifiable', () {
      final cols = ['a', 'b'];
      final d = t('x', columns: cols);
      cols.add('c');
      expect(d.columns, ['a', 'b']);
      expect(() => d.columns.add('z'), throwsUnsupportedError);
    });
  });

  group('SyncSchemaDescriptor validation', () {
    test('rejects duplicate table names', () {
      expect(
        () => SyncSchemaDescriptor([t('a'), t('a')]),
        throwsA(isA<DescriptorException>()),
      );
    });

    test('rejects unknown parents and self parents', () {
      expect(
        () => SyncSchemaDescriptor([
          t('a', parents: ['ghost'])
        ]),
        throwsA(isA<DescriptorException>()),
      );
      expect(
        () => SyncSchemaDescriptor([
          t('a', parents: ['a'])
        ]),
        throwsA(isA<DescriptorException>()),
      );
    });

    test('rejects cycles', () {
      expect(
        () => SyncSchemaDescriptor([
          t('a', parents: ['b']),
          t('b', parents: ['c']),
          t('c', parents: ['a']),
        ]),
        throwsA(isA<DescriptorException>()),
      );
    });

    test('an enabled table cannot hang under a disabled parent', () {
      expect(
        () => SyncSchemaDescriptor([
          t('a', enabled: false),
          t('b', parents: ['a']),
        ]),
        throwsA(isA<DescriptorException>()),
      );
    });

    test('topological order puts parents first and is deterministic', () {
      final d = SyncSchemaDescriptor([
        t('subtasks', parents: ['tasks']),
        t('tasks', parents: ['projects']),
        t('task_tags', parents: ['tasks', 'tags']),
        t('tags'),
        t('projects', parents: ['areas']),
        t('areas'),
        t('device', cls: SyncClass.localOnly, enabled: false),
      ]);
      final order = d.topologicalOrder;
      expect(order.contains('device'), isFalse);
      for (final table in d.enabledTables) {
        for (final p in table.parents) {
          expect(
            order.indexOf(p),
            lessThan(order.indexOf(table.name)),
            reason: '$p before ${table.name}',
          );
        }
      }
      expect(order,
          ['areas', 'projects', 'tags', 'tasks', 'subtasks', 'task_tags']);
    });

    test('lookup finds enabled tables and refuses disabled ones', () {
      final d = SyncSchemaDescriptor([
        t('a'),
        t('local', cls: SyncClass.localOnly, enabled: false),
      ]);
      expect(d.enabled('a').name, 'a');
      expect(() => d.enabled('local'), throwsA(isA<DescriptorException>()));
      expect(() => d.enabled('ghost'), throwsA(isA<DescriptorException>()));
    });
  });

  group('checkRow', () {
    final d = SyncSchemaDescriptor([tasksTable(), ledgerTable()]);

    test('accepts a row using only listed columns', () {
      d.checkRow(row(at: hlc(1), values: {'title': 'x', 'notes': 'n'}));
    });

    test('rejects an unknown column, so a derived value cannot ride along', () {
      expect(
        () => d.checkRow(row(at: hlc(1), values: {'balance_minor': 5})),
        throwsA(isA<DescriptorException>()),
      );
    });

    test('rejects a row of a disabled or unknown table', () {
      expect(
        () => d.checkRow(row(table: 'ghost', at: hlc(1))),
        throwsA(isA<DescriptorException>()),
      );
    });
  });
}
