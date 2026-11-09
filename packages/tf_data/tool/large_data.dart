/// Command-line launcher of the large-database generator (P9-T09); the
/// generator itself is `package:tf_data/large_data.dart`.
///
/// ```bash
/// dart run tool/large_data.dart /tmp/large.sqlite [seed]   # this package
/// dart tool/make_large_db.dart /tmp/large.sqlite [seed]    # repository root
/// ```
library;

import 'dart:io';

import 'package:drift/native.dart';
import 'package:tf_data/large_data.dart';
import 'package:tf_data/tf_data.dart';

/// `dart run tool/large_data.dart <path.sqlite> [seed]`.
Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/large_data.dart <path.sqlite> [seed]');
    exitCode = 64;
    return;
  }
  final file = File(args.first);
  if (file.existsSync()) {
    stderr.writeln('${file.path} exists; refusing to overwrite it.');
    exitCode = 73;
    return;
  }
  final seed = args.length > 1 ? int.parse(args[1]) : 20261109;
  final db = TaskFlowDatabase(NativeDatabase(file));
  try {
    final watch = Stopwatch()..start();
    await db.customSelect('SELECT 1').get(); // opens and migrates
    final summary = await LargeDataGenerator(seed: seed).populate(db);
    stdout.writeln('wrote ${file.path} in ${watch.elapsedMilliseconds} ms: '
        '$summary');
  } finally {
    await db.close();
  }
}
