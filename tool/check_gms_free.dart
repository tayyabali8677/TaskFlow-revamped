// GMS-free gate for release artifacts (P9-T11, ROADMAP section 4).
//
//   dart tool/check_gms_free.dart [--manifest FILE] [--deps FILE]... [--lock FILE]
//
// Scans text for Google Play Services / Firebase / Play Core traces:
//   --manifest  the MERGED AndroidManifest.xml (a plugin can merge a
//               com.google.android.gms meta-data or service in)
//   --deps      output of `./gradlew :app:dependencies --configuration ...`
//               (repeatable)
//   --lock      pubspec.lock (forbidden Dart packages)
// Exits 1 on any hit, 2 on a usage problem. tool/check_no_gms.sh remains the
// quick debug-build check; this one is what the release workflows run, on the
// merged release manifest.
import 'dart:io';

final _forbiddenText = RegExp(
  r'com\.google\.android\.gms|com\.google\.firebase|com\.google\.android\.play\b|'
  r'com\.google\.android\.play\.|play-services|firebase-|firebase_|'
  r'com\.huawei\.hms|com\.google\.android\.datatransport',
);
final _forbiddenPackage = RegExp(
  r'^  (firebase[a-z_]*|google_mobile_ads|google_sign_in[a-z_]*|'
  r'google_api_availability|push|huawei_[a-z_]+|in_app_update|in_app_review):',
  multiLine: true,
);

/// Lines of [text] that mention a forbidden artifact, prefixed with [label].
List<String> findGmsHits(String label, String text) {
  final out = <String>[];
  final lines = text.split('\n');
  for (var i = 0; i < lines.length; i++) {
    if (_forbiddenText.hasMatch(lines[i])) {
      out.add('$label:${i + 1}: ${lines[i].trim()}');
    }
  }
  return out;
}

/// Forbidden Dart packages in a pubspec.lock.
List<String> findForbiddenPackages(String label, String lock) => [
  for (final m in _forbiddenPackage.allMatches(lock))
    '$label: forbidden package ${m[1]}',
];

void main(List<String> args) {
  final manifests = <String>[];
  final deps = <String>[];
  final locks = <String>[];
  for (var i = 0; i < args.length; i++) {
    if (i + 1 >= args.length) break;
    switch (args[i]) {
      case '--manifest':
        manifests.add(args[++i]);
      case '--deps':
        deps.add(args[++i]);
      case '--lock':
        locks.add(args[++i]);
    }
  }
  final inputs = [...manifests, ...deps, ...locks];
  if (inputs.isEmpty || inputs.any((f) => !File(f).existsSync())) {
    stderr.writeln(
      'check_gms_free: give --manifest/--deps/--lock files that exist',
    );
    exitCode = 2;
    return;
  }
  final hits = <String>[];
  for (final f in [...manifests, ...deps]) {
    final text = File(f).readAsStringSync();
    if (text.trim().isEmpty) {
      stderr.writeln(
        'check_gms_free: $f is empty; refusing to call that clean',
      );
      exitCode = 2;
      return;
    }
    hits.addAll(findGmsHits(f, text));
  }
  for (final f in locks) {
    hits.addAll(findForbiddenPackages(f, File(f).readAsStringSync()));
  }
  if (hits.isNotEmpty) {
    hits.forEach(stderr.writeln);
    stderr.writeln('check_gms_free: FAILED (${hits.length} hit(s))');
    exitCode = 1;
    return;
  }
  stdout.writeln('check_gms_free: clean (${inputs.length} input(s))');
}
