/// Loading the synthetic fixtures, and the helpers that build file bytes.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

/// The directory holding `minimal.json` and `rich.json`.
Future<Directory> fixtureDir() async {
  final uri = await Isolate.resolvePackageUri(
    Uri.parse('package:tf_import/tf_import.dart'),
  );
  // <package>/lib/tf_import.dart -> <package>/test/fixtures/synthetic
  final root = File.fromUri(uri!).parent.parent;
  return Directory('${root.path}/test/fixtures/synthetic');
}

Future<Uint8List> fixtureBytes(String name) async {
  final dir = await fixtureDir();
  return File('${dir.path}/$name.json').readAsBytes();
}

Future<Map<String, Object?>> fixtureJson(String name) async =>
    jsonDecode(utf8.decode(await fixtureBytes(name))) as Map<String, Object?>;

/// Gzip of the compact JSON of [json], as the old app's `.taskflow.gz` is.
Uint8List gzipCompact(Map<String, Object?> json) =>
    Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(json))));

/// The old app's other flavour: pretty-printed plain JSON.
Uint8List plainPretty(Map<String, Object?> json) => Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(json)),
    );

/// The legacy source tree, when it is checked out next to this repo.
const String legacySrc = '/home/user/taskflow/src';

bool get legacySrcPresent => Directory(legacySrc).existsSync();
