/// The repository boundary (`00-STAGE-A-DECISIONS.md` section 1.2): widgets
/// never see Drift or `tf_data/src/*`. Only `lib/src/di/` may open a database.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Violations of the boundary in [source], which lives at [path] (relative to
/// the app, forward slashes).
List<String> findArchitectureViolations(String path, String source) {
  if (path.startsWith('lib/src/di/')) return const [];
  final violations = <String>[];
  final lines = source.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final trimmed = line.trimLeft();
    if (trimmed.startsWith('//')) continue;
    final at = '$path:${i + 1}';
    if (RegExp(r'''^\s*(?:import|export)\s+['"]package:drift/''')
        .hasMatch(line)) {
      violations.add('$at imports package:drift');
    }
    if (RegExp(r'''^\s*(?:import|export)\s+['"]package:sqlite3/''')
        .hasMatch(line)) {
      violations.add('$at imports package:sqlite3');
    }
    if (RegExp(r'''^\s*(?:import|export)\s+['"]package:tf_data/src/''')
        .hasMatch(line)) {
      violations.add('$at imports package:tf_data/src/');
    }
    if (RegExp(r'\bTaskFlowDatabase\b').hasMatch(line)) {
      violations.add('$at references TaskFlowDatabase');
    }
  }
  return violations;
}

void main() {
  group('scanner', () {
    test('flags drift, sqlite3 and tf_data/src imports', () {
      expect(
        findArchitectureViolations(
          'lib/src/features/x.dart',
          "import 'package:drift/drift.dart';",
        ),
        hasLength(1),
      );
      expect(
        findArchitectureViolations(
          'lib/src/features/x.dart',
          'import "package:sqlite3/sqlite3.dart";',
        ),
        hasLength(1),
      );
      expect(
        findArchitectureViolations(
          'lib/src/features/x.dart',
          "import 'package:tf_data/src/database.dart';",
        ),
        hasLength(1),
      );
      expect(
        findArchitectureViolations(
          'lib/src/features/x.dart',
          "export 'package:drift/native.dart';",
        ),
        hasLength(1),
      );
    });

    test('flags TaskFlowDatabase outside di', () {
      expect(
        findArchitectureViolations(
          'lib/src/features/x.dart',
          'final TaskFlowDatabase db;',
        ),
        hasLength(1),
      );
    });

    test('allows the public tf_data barrel and comments', () {
      expect(
        findArchitectureViolations(
          'lib/src/features/x.dart',
          "import 'package:tf_data/tf_data.dart';\n"
              '// TaskFlowDatabase is only named in di',
        ),
        isEmpty,
      );
    });

    test('allows everything inside lib/src/di/', () {
      expect(
        findArchitectureViolations(
          'lib/src/di/providers.dart',
          "import 'package:drift/drift.dart';\nTaskFlowDatabase x;",
        ),
        isEmpty,
      );
    });
  });

  test('app source respects the repository boundary', () {
    final violations = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll(r'\', '/');
      violations.addAll(
        findArchitectureViolations(path, entity.readAsStringSync()),
      );
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
