/// `dart run bin/l10n_check.dart --arb-dir <dir> [--src-dir <dir>]`, normally
/// started through the repository's `tool/l10n_check.dart`. The file system
/// half of the ARB checks; the rules live in `lib/src/l10n/arb_check.dart`.
library;

import 'dart:convert';
import 'dart:io';

import 'package:tf_domain/src/l10n/arb_check.dart';
import 'package:tf_domain/src/l10n/pseudo_locale.dart';

Future<void> main(List<String> args) async {
  // A returned int is ignored by the VM; the exit code must be set.
  exitCode = runL10nCheck(args, stdout);
}

/// Loads `app_<locale>.arb` files from [dir], keyed by locale
/// (`en`, `ur`, `zh_Hans`).
Map<String, Map<String, dynamic>> loadArbDir(Directory dir) {
  final out = <String, Map<String, dynamic>>{};
  final files = dir
      .listSync()
      .whereType<File>()
      .where((f) => RegExp(r'app_[\w]+\.arb$').hasMatch(f.path))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in files) {
    final name = f.uri.pathSegments.last;
    final locale = name.substring('app_'.length, name.length - '.arb'.length);
    out[locale] = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  }
  return out;
}

/// Command line entry point shared by `bin/l10n_check.dart` and the tests.
/// Returns the exit code: 0 clean, 1 errors, 2 bad usage.
///
/// ```text
/// --arb-dir <dir>        directory of app_<locale>.arb (required)
/// --src-dir <dir>        Dart sources to scan for unused keys (optional)
/// --allow-missing <loc>  treat missing keys in <loc> as warnings (repeatable)
/// --allow-unused <key>   keys that are read in ways the scan cannot see
/// --template <locale>    default en
/// --write-pseudo <dir>   also write app_en_XA.arb and app_ar_XB.arb there
/// ```
int runL10nCheck(List<String> args, StringSink out) {
  String? arbDir;
  String? srcDir;
  var template = 'en';
  String? pseudoDir;
  final allowMissing = <String>{};
  final allowUnused = <String>{};
  for (var i = 0; i < args.length; i++) {
    String next() {
      if (i + 1 >= args.length)
        throw FormatException('${args[i]} needs a value');
      return args[++i];
    }

    switch (args[i]) {
      case '--arb-dir':
        arbDir = next();
      case '--src-dir':
        srcDir = next();
      case '--template':
        template = next();
      case '--write-pseudo':
        pseudoDir = next();
      case '--allow-missing':
        allowMissing.add(next());
      case '--allow-unused':
        allowUnused.add(next());
      default:
        out.writeln('unknown argument ${args[i]}');
        return 2;
    }
  }
  if (arbDir == null) {
    out.writeln('usage: l10n_check --arb-dir <dir> [--src-dir <dir>] '
        '[--allow-missing <locale>] [--allow-unused <key>]');
    return 2;
  }
  final dir = Directory(arbDir);
  if (!dir.existsSync()) {
    out.writeln('no such directory: $arbDir');
    return 2;
  }
  final arbs = loadArbDir(dir);
  Set<String>? used;
  if (srcDir != null) {
    used = scanUsedKeys([
      for (final f in Directory(srcDir).listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart')) f.readAsStringSync(),
    ]);
  }
  if (pseudoDir != null) {
    final base = arbs[template];
    if (base == null) {
      out.writeln('no template ARB to build pseudo-locales from');
      return 1;
    }
    Directory(pseudoDir).createSync(recursive: true);
    for (final (kind, name) in [
      (PseudoKind.accented, 'en_XA'),
      (PseudoKind.rtl, 'ar_XB'),
    ]) {
      File('$pseudoDir/app_$name.arb').writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(pseudoArb(base, kind: kind))}\n',
      );
    }
    out.writeln('wrote pseudo-locales en_XA and ar_XB to $pseudoDir');
  }
  final issues = checkArbs(
    arbs,
    template: template,
    used: used,
    allowUnused: allowUnused,
    allowMissingIn: allowMissing,
  );
  for (final issue in issues) {
    out.writeln(issue);
  }
  final errors = issues.where((i) => i.error).length;
  final templateKeys =
      arbs[template]?.keys.where((k) => !k.startsWith('@')).length ?? 0;
  out.writeln(
    'l10n_check: ${arbs.length} locale(s) [${arbs.keys.join(', ')}], '
    '$templateKeys template keys, $errors error(s), '
    '${issues.length - errors} warning(s)',
  );
  return errors == 0 ? 0 : 1;
}
