/// Prints the scripted conflict scenarios of the real-device sync proof and
/// checks the comparison data exported from the devices.
///
///     dart run tf_sync:conflict_script steps
///     dart run tf_sync:conflict_script verify a.json b.json c.json
///
/// `verify` exits 0 when every report shows the same data, 1 when they differ
/// or a file cannot be read, 2 on bad usage.
library;

import 'dart:io';

import 'package:tf_sync/proof.dart';

const String _usage = '''
Usage:
  conflict_script steps
  conflict_script verify <report.json> <report.json> [<report.json> ...]
''';

/// Runs the command; split from [main] so tests call it without a process.
int run(List<String> args, StringSink out, StringSink err) {
  if (args.isEmpty) {
    err.write(_usage);
    return 2;
  }
  switch (args.first) {
    case 'steps':
      out.write('${renderCommonStepsMarkdown()}\n\n${renderProofMarkdown()}');
      return 0;
    case 'verify':
      final files = args.skip(1).toList();
      if (files.length < 2) {
        err.write(_usage);
        return 2;
      }
      final reports = <DigestReport>[];
      for (final path in files) {
        try {
          reports.add(DigestReport.decode(File(path).readAsStringSync()));
        } on FormatException catch (e) {
          err.writeln('$path: ${e.message}');
          return 1;
        } on FileSystemException catch (e) {
          err.writeln('$path: ${e.message}');
          return 1;
        }
      }
      final problems = DigestReport.compare(reports);
      if (problems.isEmpty) {
        out.writeln(
          'MATCH: ${reports.length} devices show the same data '
          '(${reports.first.digest.padRight(12).substring(0, 12).trim()}).',
        );
        return 0;
      }
      out.writeln('MISMATCH:');
      for (final p in problems) {
        out.writeln('  $p');
      }
      return 1;
    default:
      err.write(_usage);
      return 2;
  }
}

void main(List<String> args) {
  exitCode = run(args, stdout, stderr);
}
