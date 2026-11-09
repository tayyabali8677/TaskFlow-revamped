/// Repository-root launcher for the ARB checker (P9-T01).
///
/// ```bash
/// dart tool/l10n_check.dart                    # the app's ARBs and sources
/// dart tool/l10n_check.dart --allow-missing ur # ur is still being translated
/// dart tool/l10n_check.dart --write-pseudo /tmp/pseudo
/// dart tool/l10n_check.dart --arb-dir some/dir --src-dir some/src
/// ```
///
/// Checks that every `app_<locale>.arb` has the template's keys, placeholders
/// and plural/select structure, that plural branches are the ones the language
/// has, and (with the default `--src-dir`) that no key is unused. Exit code 1
/// means errors. The rules live in `packages/tf_domain`
/// (`lib/src/l10n/arb_check.dart`) so they are tested like other code; a
/// script outside a package cannot resolve `package:` imports, so this runs the
/// package's own executable.
library;

import 'dart:io';

Future<void> main(List<String> args) async {
  // A returned int is ignored by the VM; the exit code must be set.
  exitCode = await _run(args);
}

Future<int> _run(List<String> args) async {
  final root = File.fromUri(Platform.script).parent.parent;
  final pkg = Directory('${root.path}/packages/tf_domain');
  if (!pkg.existsSync()) {
    stderr.writeln('Cannot find ${pkg.path}');
    return 1;
  }

  final forwarded = <String>[];
  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    const paths = {'--arb-dir', '--src-dir', '--write-pseudo'};
    if (paths.contains(a) && i + 1 < args.length) {
      forwarded
        ..add(a)
        ..add(_absolute(args[++i]));
    } else {
      forwarded.add(a);
    }
  }
  if (!forwarded.contains('--arb-dir')) {
    forwarded.addAll(['--arb-dir', '${root.path}/apps/taskflow/lib/l10n']);
    if (!forwarded.contains('--src-dir')) {
      forwarded.addAll(['--src-dir', '${root.path}/apps/taskflow/lib/src']);
    }
  }

  final process = await Process.start(
    Platform.resolvedExecutable,
    ['run', 'bin/l10n_check.dart', ...forwarded],
    workingDirectory: pkg.path,
    mode: ProcessStartMode.inheritStdio,
  );
  return process.exitCode;
}

String _absolute(String path) =>
    File(path).isAbsolute ? path : File(path).absolute.path;
