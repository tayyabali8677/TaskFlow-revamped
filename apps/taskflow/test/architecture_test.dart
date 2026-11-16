/// The repository boundary (`00-STAGE-A-DECISIONS.md` section 1.2): widgets
/// never see Drift or `tf_data/src/*`. Only `lib/src/di/` may open a database.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/source_scan.dart';

final _directive = RegExp(
  r"""\b(?:import|export)\s+['"]([^'"]+)['"]""",
);

/// Violations of the boundary in [source], which lives at [path] (relative to
/// the app, forward slashes). Matches whole directives, so a line break inside
/// an import does not hide it, and catches relative imports that reach into
/// `tf_data/lib/src`.
List<String> findArchitectureViolations(String path, String source) {
  if (path.startsWith('lib/src/di/')) return const [];
  final code = stripComments(source);
  final violations = <String>[];
  int lineOf(int offset) =>
      '\n'.allMatches(code.substring(0, offset)).length + 1;

  for (final m in _directive.allMatches(code)) {
    final uri = m[1]!;
    final at = '$path:${lineOf(m.start)}';
    if (uri.startsWith('package:drift/')) {
      violations.add('$at imports package:drift');
    } else if (uri.startsWith('package:sqlite3/')) {
      violations.add('$at imports package:sqlite3');
    } else if (uri.startsWith('package:file_picker/') &&
        !path.endsWith('/data_backup/file_gateway.dart')) {
      // Native dialogs sit behind FileGateway so tests inject bytes.
      violations.add('$at imports package:file_picker outside FileGateway');
    } else if (uri.startsWith('package:audioplayers/') &&
        !path.endsWith('/audio/audioplayers_engine.dart')) {
      // The sound plugin sits behind FocusAudioEngine so tests inject a fake.
      violations.add('$at imports package:audioplayers outside its engine');
    } else if ((uri.startsWith('package:sherpa_onnx/') ||
            uri.startsWith('package:record/')) &&
        !path.endsWith('/platform/voice/sherpa_voice_engine.dart')) {
      // The speech engine and the microphone sit behind VoiceEngine
      // (P15-T10) so tests inject a fake and nothing else opens the mic.
      violations.add('$at imports $uri outside the voice engine');
    } else if (uri.startsWith('package:tf_data/src/') ||
        RegExp(r'tf_data/lib/src/').hasMatch(uri)) {
      violations.add('$at imports tf_data/src');
    }
  }
  for (final m in RegExp(r'\bTaskFlowDatabase\b').allMatches(code)) {
    violations.add('$path:${lineOf(m.start)} references TaskFlowDatabase');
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

    test('flags a multi-line import and a relative path into tf_data/src', () {
      expect(
        findArchitectureViolations(
          'lib/src/features/x.dart',
          "import\n    'package:drift/drift.dart';",
        ),
        hasLength(1),
      );
      expect(
        findArchitectureViolations(
          'lib/src/features/x.dart',
          "import '../../../../packages/tf_data/lib/src/database.dart';",
        ),
        hasLength(1),
      );
    });

    test('ignores block comments and strings of comments', () {
      expect(
        findArchitectureViolations(
          'lib/src/features/x.dart',
          "/* import 'package:drift/drift.dart'; */\n// TaskFlowDatabase",
        ),
        isEmpty,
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

    test('audioplayers is allowed only in its engine file', () {
      const src = "import 'package:audioplayers/audioplayers.dart';";
      expect(
        findArchitectureViolations('lib/src/features/x.dart', src),
        hasLength(1),
      );
      expect(
        findArchitectureViolations(
          'lib/src/features/focus/sound/focus_sound_controller.dart',
          src,
        ),
        hasLength(1),
      );
      expect(
        findArchitectureViolations(
          'lib/src/audio/audioplayers_engine.dart',
          src,
        ),
        isEmpty,
      );
    });

    test('sherpa_onnx and record are allowed only in the voice engine', () {
      const imp = "import 'package:sherpa_onnx/sherpa_onnx.dart';\n"
          "import 'package:record/record.dart';\n";
      expect(
        findArchitectureViolations(
            'lib/src/platform/voice/sherpa_voice_engine.dart', imp),
        isEmpty,
      );
      expect(
        findArchitectureViolations(
            'lib/src/features/capture/voice/voice_panel.dart', imp),
        hasLength(2),
      );
    });

    test('file_picker is allowed only in the file gateway', () {
      const src = "import 'package:file_picker/file_picker.dart';";
      expect(
        findArchitectureViolations('lib/src/features/x.dart', src),
        hasLength(1),
      );
      expect(
        findArchitectureViolations(
          'lib/src/features/settings/data_backup/file_gateway.dart',
          src,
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
