/// Tests for the legacy (old app) id derivation, P0-T16.
///
/// The expected values below are golden vectors produced by CPython's
/// `uuid.uuid5`, chained from the TaskFlow root namespace. They are frozen:
/// changing the `legacy` namespace invalidates every imported id, and the
/// same export imported on two devices would stop producing the same rows.
library;

import 'package:tf_domain/tf_domain.dart';
import 'package:test/test.dart';

void main() {
  group('legacyNamespace', () {
    test('is frozen', () {
      expect(
        legacyNamespace.toString(),
        '551ecd09-34eb-5931-bfa7-b8b534ceafcb',
      );
      expect(legacyNamespace.version, 5);
    });
  });

  group('tryReuseLegacyUuid', () {
    test('reuses a lowercase UUID unchanged', () {
      const id = '0b9d6a4e-3c1f-4d2a-9e57-1f2a3b4c5d6e';
      expect(tryReuseLegacyUuid(id)?.toString(), id);
    });

    test('lower-cases an uppercase or mixed-case UUID', () {
      expect(
        tryReuseLegacyUuid('0B9D6A4E-3C1F-4D2A-9E57-1F2A3B4C5D6E')?.toString(),
        '0b9d6a4e-3c1f-4d2a-9e57-1f2a3b4c5d6e',
      );
      expect(
        tryReuseLegacyUuid('0b9D6a4E-3c1F-4d2A-9e57-1F2a3B4c5D6e')?.toString(),
        '0b9d6a4e-3c1f-4d2a-9e57-1f2a3b4c5d6e',
      );
    });

    test('returns null for anything that is not a strict UUID', () {
      for (final bad in [
        '',
        'profile',
        'program',
        '0b9d6a4e3c1f4d2a9e571f2a3b4c5d6e', // no hyphens
        '0b9d6a4e-3c1f-4d2a-9e57-1f2a3b4c5d6', // short
        '0b9d6a4e-3c1f-4d2a-9e57-1f2a3b4c5d6e0', // long
        '0b9d6a4e-3c1f-4d2a-9e57-1f2a3b4c5d6g', // non-hex
        ' 0b9d6a4e-3c1f-4d2a-9e57-1f2a3b4c5d6e', // padded
        '{0b9d6a4e-3c1f-4d2a-9e57-1f2a3b4c5d6e}',
      ]) {
        expect(tryReuseLegacyUuid(bad), isNull, reason: 'input "$bad"');
      }
    });
  });

  group('legacyId', () {
    test('reuses a valid UUID, ignoring the collection', () {
      const id = '0B9D6A4E-3C1F-4D2A-9E57-1F2A3B4C5D6E';
      expect(
        legacyId('tasks', id).toString(),
        '0b9d6a4e-3c1f-4d2a-9e57-1f2a3b4c5d6e',
      );
      expect(legacyId('projects', id), legacyId('tasks', id));
    });

    test('derives a frozen v5 for the singleton ids', () {
      expect(
        legacyId('rpgProfile', 'profile').toString(),
        'bd56e15c-09b0-539f-a0f0-9b795f470a81',
      );
      expect(
        legacyId('rpgProgram', 'program').toString(),
        'ea74a1da-9bc4-5862-9fa3-4f5a3170bb43',
      );
      expect(
        legacyId('tasks', 'not-a-uuid').toString(),
        'e73f4eac-5aea-50a1-b449-fce2e2accf46',
      );
    });

    test('the collection is part of the identity for derived ids', () {
      expect(legacyId('tasks', 'x'), isNot(legacyId('projects', 'x')));
    });

    test('is deterministic', () {
      expect(legacyId('tasks', 'abc'), legacyId('tasks', 'abc'));
    });

    test('rejects an empty id or collection', () {
      expect(() => legacyId('tasks', ''), throwsArgumentError);
      expect(() => legacyId('', 'abc'), throwsArgumentError);
    });

    test('rejects the separator in a derived id or collection', () {
      expect(() => legacyId('tasks', 'a|b'), throwsArgumentError);
      expect(() => legacyId('ta|sks', 'abc'), throwsArgumentError);
    });
  });

  group('derivedLegacyId', () {
    test('matches the frozen vectors for tags and host tasks', () {
      expect(
        derivedLegacyId('tag', ['work']).toString(),
        '40293516-e469-5a68-8392-41f09ad64f64',
      );
      expect(
        derivedLegacyId('recurringTask', ['abc']).toString(),
        '08c6ce60-8ea7-56e6-8efd-da6646ae0137',
      );
    });

    test('a multi-part key joins with the separator', () {
      expect(
        derivedLegacyId('taskTag', ['t1', 'g1']),
        Uuid.v5(legacyNamespace, 'taskTag|t1|g1'),
      );
    });

    test('rejects empty kind, no parts, empty part and separators', () {
      expect(() => derivedLegacyId('', ['a']), throwsArgumentError);
      expect(() => derivedLegacyId('tag', []), throwsArgumentError);
      expect(() => derivedLegacyId('tag', ['']), throwsArgumentError);
      expect(() => derivedLegacyId('tag', ['a|b']), throwsArgumentError);
      expect(() => derivedLegacyId('t|ag', ['a']), throwsArgumentError);
    });

    test('shares a keyspace with legacyId for derived ids, by design', () {
      // Both are v5 of the legacy namespace over 'tag|work'.
      expect(derivedLegacyId('tag', ['work']), legacyId('tag', 'work'));
    });
  });

  group('legacyIdCollisions', () {
    test('finds two ids that differ only by letter case', () {
      const lower = '0b9d6a4e-3c1f-4d2a-9e57-1f2a3b4c5d6e';
      const upper = '0B9D6A4E-3C1F-4D2A-9E57-1F2A3B4C5D6E';
      final found = legacyIdCollisions('tasks', [lower, 'other', upper]);
      expect(found, hasLength(1));
      expect(found[Uuid.parse(lower)], unorderedEquals([lower, upper]));
    });

    test('exact duplicates are not collisions', () {
      const id = '0b9d6a4e-3c1f-4d2a-9e57-1f2a3b4c5d6e';
      expect(legacyIdCollisions('tasks', [id, id]), isEmpty);
    });

    test('distinct non-UUID ids never collide; invalid ones are skipped', () {
      expect(legacyIdCollisions('tasks', ['a', 'b', 'A', '', 'x|y']), isEmpty);
    });

    test('three spellings are all reported', () {
      const a = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
      const b = 'AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAAA';
      const c = 'aaaaaaaa-AAAA-4aaa-8AAA-aaaaaaaaaaaa';
      final found = legacyIdCollisions('tasks', [a, b, c]);
      expect(found.values.single, hasLength(3));
    });
  });
}
