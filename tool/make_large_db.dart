/// Repository-root launcher for the seeded large-database generator (P9-T09).
///
/// ```bash
/// dart tool/make_large_db.dart /tmp/taskflow-large.sqlite [seed]
/// ```
///
/// Writes a database with 10,000 tasks, 5 years of ledger rows (20,000),
/// habits, notes and focus sessions. The generator lives in
/// `packages/tf_data/tool/large_data.dart` (so the budget tests share it); a
/// script outside a package cannot resolve `package:` imports, so this runs it
/// from the package directory. Refuses to overwrite an existing file.
library;

import 'dart:io';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('usage: dart tool/make_large_db.dart <path.sqlite> [seed]');
    exitCode = 64;
    return;
  }
  final root = File.fromUri(Platform.script).parent.parent;
  final pkg = Directory('${root.path}/packages/tf_data');
  // The child runs in the package, so the path must be absolute against the
  // caller's directory first.
  final target = File(args.first).absolute.path;
  final result = await Process.start(
    Platform.resolvedExecutable,
    ['run', 'tool/large_data.dart', target, ...args.skip(1)],
    workingDirectory: pkg.path,
    mode: ProcessStartMode.inheritStdio,
  );
  exitCode = await result.exitCode;
}
