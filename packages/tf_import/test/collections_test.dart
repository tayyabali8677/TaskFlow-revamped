/// The collection list and the fixtures against the old app's own source.
///
/// These tests read `/home/user/taskflow/src` when it is checked out and are
/// skipped otherwise. They are what stops this package inventing a field or
/// drifting from the key list the old exporter really writes.
library;

import 'dart:io';

import 'package:test/test.dart';
import 'package:tf_import/tf_import.dart';

import 'support/fixtures.dart';

const _skip = 'legacy source tree not present';

void main() {
  group('collection list', () {
    test('has 49 unique entries', () {
      expect(legacyCollectionKeys, hasLength(49));
      expect(legacyCollectionKeys.toSet(), hasLength(49));
    });

    test('mapped and deferred partition the 49 exactly', () {
      expect(mappedCollections, hasLength(13));
      expect(deferredPhase, hasLength(36));
      final union = {...mappedCollections, ...deferredPhase.keys};
      expect(union, legacyCollectionKeys.toSet());
      expect(
        mappedCollections.toSet().intersection(deferredPhase.keys.toSet()),
        isEmpty,
      );
    });

    test('the five required collections are the first five', () {
      expect(legacyRequiredCollections, legacyCollectionKeys.take(5).toSet());
    });

    test(
      'equals the key list of exportAppData() in export.ts, in order',
      () {
        final text = File('$legacySrc/lib/sync/export.ts').readAsStringSync();
        final start = text.indexOf('const [');
        final end = text.indexOf('] = await Promise.all');
        expect(start, greaterThan(-1));
        expect(end, greaterThan(start));
        final keys = text
            .substring(start + 'const ['.length, end)
            .split(RegExp(r'[,\s]+'))
            .where((s) => s.isNotEmpty)
            .toList();
        expect(legacyCollectionKeys, keys);

        // And the returned object carries the same set plus the three
        // container keys.
        final ret = text.substring(text.indexOf('return {'));
        for (final k in legacyCollectionKeys) {
          expect(ret, contains(k), reason: k);
        }
      },
      skip: legacySrcPresent ? false : _skip,
    );

    test(
      'equals the optional-and-required fields of the AppData interface',
      () {
        final types = _TsTypes.load();
        expect(types.appDataCollections.keys.toList()..sort(),
            legacyCollectionKeys.toList()..sort());
      },
      skip: legacySrcPresent ? false : _skip,
    );
  });

  group('fixtures match the real TypeScript types', () {
    for (final name in ['minimal', 'rich']) {
      test('$name.json uses only declared fields and all required ones',
          () async {
        final types = _TsTypes.load();
        final json = await fixtureJson(name);

        expect(json['version'], 2);
        for (final entry in types.appDataCollections.entries) {
          final rows = json[entry.key];
          if (rows == null) {
            expect(types.requiredCollections, isNot(contains(entry.key)));
            continue;
          }
          final fields = types.fields(entry.value);
          for (final row in (rows as List<Object?>)) {
            final map = row! as Map<String, Object?>;
            for (final key in map.keys) {
              expect(fields.all, contains(key),
                  reason: '${entry.key}[].$key is not on ${entry.value}');
            }
            for (final key in fields.required) {
              expect(map.keys, contains(key),
                  reason: '${entry.key}[] lacks required $key');
            }
          }
        }
      }, skip: legacySrcPresent ? false : _skip);
    }

    test('rich.json has every collection non-empty', () async {
      final json = await fixtureJson('rich');
      for (final key in legacyCollectionKeys) {
        expect(json[key], isA<List<Object?>>(), reason: key);
        expect(json[key], isNotEmpty, reason: key);
      }
    });
  });
}

/// A just-enough reader of `types/index.ts`: interface field names and
/// whether each is optional.
final class _TsTypes {
  _TsTypes(this._text);

  factory _TsTypes.load() =>
      _TsTypes(File('$legacySrc/types/index.ts').readAsStringSync());

  final String _text;

  String _body(String interfaceName) {
    final match =
        RegExp('export interface $interfaceName \\{\n(.*?)\n\\}', dotAll: true)
            .firstMatch(_text);
    if (match == null) fail('interface $interfaceName not found');
    return match.group(1)!;
  }

  /// `collection key -> element type name`, from the `AppData` interface.
  Map<String, String> get appDataCollections => {
        for (final m in RegExp(r'^  (\w+)\??: (\w+)\[\]', multiLine: true)
            .allMatches(_body('AppData')))
          m.group(1)!: m.group(2)!,
      };

  /// Collections declared without `?` in `AppData`.
  Set<String> get requiredCollections => {
        for (final m in RegExp(r'^  (\w+): (\w+)\[\]', multiLine: true)
            .allMatches(_body('AppData')))
          m.group(1)!,
      };

  ({Set<String> all, Set<String> required}) fields(String interfaceName) {
    final all = <String>{};
    final required = <String>{};
    // Two-space indent only: nested object types are indented further.
    for (final m in RegExp(r'^  (\w+)(\??):', multiLine: true)
        .allMatches(_body(interfaceName))) {
      all.add(m.group(1)!);
      if (m.group(2) == '') required.add(m.group(1)!);
    }
    return (all: all, required: required);
  }
}
