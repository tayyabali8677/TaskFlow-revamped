/// Repository-root launcher for the export-shape probe.
///
/// ```bash
/// dart tool/inspect_export.dart /path/to/backup.taskflow.gz
/// ```
///
/// The probe itself lives in `packages/tf_import` (so it is tested like any
/// other code and shares the importer's reader). A script outside a package
/// cannot resolve `package:` imports, so this runs the package's own
/// executable from the right directory and passes its output through.
library;

import 'dart:io';

Future<void> main(List<String> args) async {
  // A returned int is ignored by the VM; the exit code must be set.
  exitCode = await _run(args);
}

Future<int> _run(List<String> args) async {
  final root = File.fromUri(Platform.script).parent.parent;
  final pkg = Directory('${root.path}/packages/tf_import');
  if (!pkg.existsSync()) {
    stderr.writeln('Cannot find ${pkg.path}');
    return 1;
  }

  // The child runs inside the package, so relative paths the caller typed
  // must be made absolute against the caller's own directory first.
  final forwarded = <String>[];
  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    if (a == '--out' && i + 1 < args.length) {
      forwarded
        ..add(a)
        ..add(_absolute(args[++i]));
    } else if (a.startsWith('-')) {
      forwarded.add(a);
    } else {
      forwarded.add(_absolute(a));
    }
  }

  // Default the output next to where the caller ran this, not inside the
  // package directory the child runs in.
  if (!forwarded.contains('--out')) {
    forwarded.addAll(['--out', _absolute('export-shape.json')]);
  }

  final process = await Process.start(
    Platform.resolvedExecutable,
    ['run', 'tf_import:inspect_export', ...forwarded],
    workingDirectory: pkg.path,
    mode: ProcessStartMode.inheritStdio,
  );
  return process.exitCode;
}

String _absolute(String path) =>
    File(path).isAbsolute ? path : File(path).absolute.path;
