/// Prints the structure of a legacy TaskFlow export, and none of its content.
///
/// ```bash
/// cd packages/tf_import
/// dart run tf_import:inspect_export /path/to/taskflow-backup-2026-10-31.taskflow.gz
/// ```
///
/// Or, from the repository root, `dart tool/inspect_export.dart <file>`.
///
/// Writes `export-shape.json` (override with `--out`) and prints a short
/// summary. The output contains counts, histograms and field names only: no
/// titles, notes, tags, amounts or ids. Paste it back to the developer.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:tf_import/tf_import.dart';

Future<void> main(List<String> args) async {
  // A returned int is ignored by the VM; the exit code must be set.
  exitCode = await _run(args);
}

Future<int> _run(List<String> args) async {
  String? path;
  var out = 'export-shape.json';
  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    if (a == '--out' && i + 1 < args.length) {
      out = args[++i];
    } else if (a == '-h' || a == '--help') {
      stdout.writeln(_usage);
      return 0;
    } else if (a.startsWith('-')) {
      stderr.writeln('Unknown option $a\n$_usage');
      return 64;
    } else if (path == null) {
      path = a;
    } else {
      stderr.writeln('Only one input file is accepted.\n$_usage');
      return 64;
    }
  }
  if (path == null) {
    stderr.writeln(_usage);
    return 64;
  }

  final file = File(path);
  if (!file.existsSync()) {
    stderr.writeln('No such file: $path');
    return 66;
  }

  final Uint8List bytes = await file.readAsBytes();
  final LegacySource source;
  try {
    source = LegacySource.fromBytes(bytes);
  } on LegacyFormatException catch (e) {
    stderr.writeln('Cannot read this file (${e.kind.name}): ${e.message}');
    return 2;
  }

  final shape = probeExport(source);
  File(out).writeAsStringSync(encodeExportShape(shape));
  stdout.write(summarizeExportShape(shape));
  stdout.writeln('Wrote $out');
  return 0;
}

const String _usage = '''
Usage: dart run tf_import:inspect_export <file> [--out export-shape.json]

<file> is a .taskflow or .taskflow.gz export from the old TaskFlow web app.
Nothing is sent anywhere; the output has structure only, no content.''';
