// Permission audit for the merged Android manifest (P9-T11).
//
//   dart tool/check_android_permissions.dart MERGED_MANIFEST [ALLOWED_LIST]
//
// Fails when the manifest declares any permission that is not in the allowed
// list (default tool/android_permissions_allowed.txt). A new permission, from
// our manifest or from a plugin that merged one in, fails CI until a person
// adds it to the list in a reviewed change. Names are compared exactly.
import 'dart:io';

final _perm = RegExp(
  r'<uses-permission(?:-sdk-23)?\b[^>]*?android:name\s*=\s*"([^"]+)"',
  dotAll: true,
);

/// Every permission the manifest asks for, sorted, without duplicates.
List<String> declaredPermissions(String manifestXml) {
  final noComments = manifestXml.replaceAll(
    RegExp(r'<!--.*?-->', dotAll: true),
    '',
  );
  return {for (final m in _perm.allMatches(noComments)) m[1]!}.toList()..sort();
}

/// The allowed names; `#` starts a comment, blank lines are ignored.
Set<String> parseAllowed(String text) => {
  for (final line in text.split('\n'))
    if (line.split('#').first.trim().isNotEmpty) line.split('#').first.trim(),
};

/// Declared permissions that are not allowed.
List<String> unapprovedPermissions(String manifestXml, Set<String> allowed) => [
  for (final p in declaredPermissions(manifestXml))
    if (!allowed.contains(p)) p,
];

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('usage: check_android_permissions.dart MANIFEST [ALLOWED]');
    exitCode = 2;
    return;
  }
  final allowedPath = args.length > 1
      ? args[1]
      : '${File.fromUri(Platform.script).parent.path}/android_permissions_allowed.txt';
  final manifest = File(args[0]);
  if (!manifest.existsSync() || !File(allowedPath).existsSync()) {
    stderr.writeln('check_android_permissions: manifest or allow list missing');
    exitCode = 2;
    return;
  }
  final xml = manifest.readAsStringSync();
  final declared = declaredPermissions(xml);
  final bad = unapprovedPermissions(
    xml,
    parseAllowed(File(allowedPath).readAsStringSync()),
  );
  if (declared.isEmpty) {
    stderr.writeln(
      'check_android_permissions: no permissions found; is '
      '${args[0]} really a manifest?',
    );
    exitCode = 2;
    return;
  }
  if (bad.isNotEmpty) {
    stderr.writeln('check_android_permissions: NOT approved:');
    for (final p in bad) {
      stderr.writeln('  $p');
    }
    stderr.writeln(
      'Review each; if intended, add it to $allowedPath with a reason.',
    );
    exitCode = 1;
    return;
  }
  stdout.writeln(
    'check_android_permissions: ${declared.length} permissions, all approved',
  );
}
