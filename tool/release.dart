// Release helper (P9-T12). Pure Dart, no packages, so it runs anywhere with
// `dart tool/release.dart ...` and from CI before any `pub get`.
//
//   version-from-tag vX.Y.Z [--offset N]
//       Prints name=, code=, msix= lines (CI appends them to GITHUB_OUTPUT).
//   check-version vX.Y.Z [--root DIR]
//       Fails unless apps/taskflow/pubspec.yaml, its msix_version and
//       CHANGELOG.md all already say X.Y.Z (a tag on an unbumped tree).
//   changelog-section X.Y.Z [--root DIR]
//       Prints that version's release notes (the release body).
//   bump patch|minor|major|X.Y.Z [--date YYYY-MM-DD] [--root DIR]
//       Rewrites pubspec `version:`, `msix_version:` and CHANGELOG.md.
//       Touches files only. It never commits and never tags.
//   tag [--root DIR]
//       On request only: creates the annotated local tag vX.Y.Z for the version
//       in the pubspec. Needs a clean tree and a CHANGELOG section. Never pushes.
//
// Version code (Android): major*10000 + minor*100 + patch (+ offset). minor and
// patch must be below 100 so the code stays monotonic. Flutter adds 1000 x ABI
// on top for split APKs. The offset is 0 for tag builds: re-running a tag must
// rebuild the same code, and a hotfix is a new patch tag.
import 'dart:io';

final class Version implements Comparable<Version> {
  const Version(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  static final _re = RegExp(r'^(\d+)\.(\d+)\.(\d+)$');

  /// Strict `X.Y.Z`, minor and patch below 100. Null otherwise.
  static Version? tryParse(String text) {
    final m = _re.firstMatch(text.trim());
    if (m == null) return null;
    final v = Version(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
    return v.minor < 100 && v.patch < 100 ? v : null;
  }

  /// `vX.Y.Z` (the only tag shape the pipelines accept).
  static Version? tryParseTag(String tag) =>
      tag.startsWith('v') ? tryParse(tag.substring(1)) : null;

  int versionCode([int offset = 0]) =>
      major * 10000 + minor * 100 + patch + offset;

  String get msix => '$major.$minor.$patch.0';

  @override
  int compareTo(Version o) => versionCode().compareTo(o.versionCode());

  @override
  bool operator ==(Object o) => o is Version && compareTo(o) == 0;

  @override
  int get hashCode => versionCode();

  @override
  String toString() => '$major.$minor.$patch';
}

class ReleaseException implements Exception {
  ReleaseException(this.message);
  final String message;
  @override
  String toString() => message;
}

final _pubspecVersion = RegExp(
  r'^version:[ \t]*(\d+\.\d+\.\d+)(?:\+(\d+))?[ \t]*$',
  multiLine: true,
);
final _msixVersion = RegExp(
  r'^([ \t]+msix_version:[ \t]*)(\S+)[ \t]*$',
  multiLine: true,
);

/// The pubspec's `version:` name, or throws.
Version readPubspecVersion(String pubspec) {
  final m = _pubspecVersion.firstMatch(pubspec);
  final v = m == null ? null : Version.tryParse(m[1]!);
  if (v == null) throw ReleaseException('pubspec has no valid `version:`');
  return v;
}

String? readMsixVersion(String pubspec) => _msixVersion.firstMatch(pubspec)?[2];

/// Rewrites `version:` (to `X.Y.Z+code`) and `msix_version:`.
String bumpPubspec(String pubspec, Version next) {
  if (!_pubspecVersion.hasMatch(pubspec)) {
    throw ReleaseException('pubspec has no `version:` line');
  }
  if (!_msixVersion.hasMatch(pubspec)) {
    throw ReleaseException('pubspec has no `msix_version:` line');
  }
  return pubspec
      .replaceFirstMapped(
        _pubspecVersion,
        (_) => 'version: $next+${next.versionCode()}',
      )
      .replaceFirstMapped(_msixVersion, (m) => '${m[1]}${next.msix}');
}

final _unreleasedHeading = RegExp(
  r'^## \[Unreleased\][ \t]*$',
  multiLine: true,
);
final _versionHeading = RegExp(r'^## \[(\d+\.\d+\.\d+)\].*$', multiLine: true);

/// Moves the Unreleased notes under a new `## [X.Y.Z] - date` heading and
/// leaves a fresh empty Unreleased section above it.
String bumpChangelog(String log, Version next, String date) {
  final m = _unreleasedHeading.firstMatch(log);
  if (m == null) throw ReleaseException('CHANGELOG.md has no [Unreleased]');
  if (_versionHeading.allMatches(log).any((h) => h[1] == '$next')) {
    throw ReleaseException('CHANGELOG.md already has a section for $next');
  }
  final rest = log.substring(m.end);
  final nextHeading = _versionHeading.firstMatch(rest);
  final body =
      (nextHeading == null ? rest : rest.substring(0, nextHeading.start))
          .trim();
  if (body.isEmpty) {
    throw ReleaseException('[Unreleased] is empty: write the notes first');
  }
  final tail = nextHeading == null ? '' : rest.substring(nextHeading.start);
  return '${log.substring(0, m.start)}## [Unreleased]\n\n'
      '## [$next] - $date\n\n$body\n${tail.isEmpty ? '' : '\n$tail'}';
}

/// Notes of one released version, without its heading. Throws if missing/empty.
String changelogSection(String log, Version v) {
  final heading = RegExp(
    '^## \\[${RegExp.escape('$v')}\\].*\$',
    multiLine: true,
  ).firstMatch(log);
  if (heading == null) throw ReleaseException('CHANGELOG.md has no section $v');
  final rest = log.substring(heading.end);
  final next = RegExp(r'^## \[', multiLine: true).firstMatch(rest);
  final body = (next == null ? rest : rest.substring(0, next.start)).trim();
  if (body.isEmpty) throw ReleaseException('CHANGELOG.md section $v is empty');
  return body;
}

Version nextVersion(Version current, String spec) {
  switch (spec) {
    case 'patch':
      return Version(current.major, current.minor, current.patch + 1);
    case 'minor':
      return Version(current.major, current.minor + 1, 0);
    case 'major':
      return Version(current.major + 1, 0, 0);
  }
  final v = Version.tryParse(spec);
  if (v == null) {
    throw ReleaseException(
      '"$spec" is not patch|minor|major|X.Y.Z '
      '(minor and patch must be below 100)',
    );
  }
  return v;
}

/// Applies a bump to the files under [root] and returns the new version.
Version bumpFiles(Directory root, String spec, {required String date}) {
  final pubspecFile = File('${root.path}/apps/taskflow/pubspec.yaml');
  final logFile = File('${root.path}/CHANGELOG.md');
  final pubspec = pubspecFile.readAsStringSync();
  final current = readPubspecVersion(pubspec);
  final next = nextVersion(current, spec);
  if (next.compareTo(current) <= 0) {
    throw ReleaseException('$next is not newer than $current');
  }
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
    throw ReleaseException('date must be YYYY-MM-DD');
  }
  // Compute both results before writing either, so a failure leaves no half.
  final newPubspec = bumpPubspec(pubspec, next);
  final newLog = bumpChangelog(logFile.readAsStringSync(), next, date);
  pubspecFile.writeAsStringSync(newPubspec);
  logFile.writeAsStringSync(newLog);
  return next;
}

/// Throws unless the tree already says [tagVersion] everywhere.
void checkVersion(Directory root, Version tagVersion) {
  final pubspec = File('${root.path}/apps/taskflow/pubspec.yaml')
      .readAsStringSync();
  final v = readPubspecVersion(pubspec);
  if (v != tagVersion) {
    throw ReleaseException('tag is v$tagVersion but pubspec version is $v');
  }
  final code = _pubspecVersion.firstMatch(pubspec)![2];
  if (code != '${tagVersion.versionCode()}') {
    throw ReleaseException(
      'pubspec build number is $code, expected '
      '${tagVersion.versionCode()}',
    );
  }
  if (readMsixVersion(pubspec) != tagVersion.msix) {
    throw ReleaseException(
      'msix_version is ${readMsixVersion(pubspec)}, '
      'expected ${tagVersion.msix}',
    );
  }
  changelogSection(
    File('${root.path}/CHANGELOG.md').readAsStringSync(),
    tagVersion,
  );
}

String _arg(List<String> args, String name, String fallback) {
  final i = args.indexOf(name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : fallback;
}

String _today() => DateTime.now().toIso8601String().substring(0, 10);

void main(List<String> args) => exitCode = runRelease(args);

int runRelease(List<String> args) {
  final root = Directory(_arg(args, '--root', '.'));
  try {
    if (args.isEmpty) throw ReleaseException('see the header of this file');
    final rest = args.skip(1).where((a) => !a.startsWith('--')).toList();
    switch (args.first) {
      case 'version-from-tag':
        final v = Version.tryParseTag(rest.isEmpty ? '' : rest.first);
        if (v == null) {
          throw ReleaseException(
            'tag must look like v1.2.3: "${rest.isEmpty ? '' : rest.first}"',
          );
        }
        final offset = int.parse(_arg(args, '--offset', '0'));
        stdout
          ..writeln('name=$v')
          ..writeln('code=${v.versionCode(offset)}')
          ..writeln('msix=${v.msix}');
      case 'check-version':
        final v = Version.tryParseTag(rest.isEmpty ? '' : rest.first);
        if (v == null) throw ReleaseException('tag must look like v1.2.3');
        checkVersion(root, v);
        stdout.writeln(
          'version $v consistent in pubspec, msix_version, CHANGELOG',
        );
      case 'changelog-section':
        final v = Version.tryParse(rest.isEmpty ? '' : rest.first);
        if (v == null) throw ReleaseException('give X.Y.Z');
        stdout.writeln(
          changelogSection(
            File('${root.path}/CHANGELOG.md').readAsStringSync(),
            v,
          ),
        );
      case 'bump':
        if (rest.isEmpty)
          throw ReleaseException('bump needs patch|minor|major|X.Y.Z');
        final v = bumpFiles(
          root,
          rest.first,
          date: _arg(args, '--date', _today()),
        );
        stdout.writeln(
          'bumped to $v (code ${v.versionCode()}). Review the diff, '
          'commit, then `dart tool/release.dart tag` if you want the tag.',
        );
      case 'tag':
        final v = readPubspecVersion(
          File('${root.path}/apps/taskflow/pubspec.yaml').readAsStringSync(),
        );
        checkVersion(root, v);
        final status = Process.runSync('git', [
          'status',
          '--porcelain',
        ], workingDirectory: root.path);
        if ((status.stdout as String).trim().isNotEmpty) {
          throw ReleaseException(
            'working tree is not clean; commit the bump first',
          );
        }
        final r = Process.runSync('git', [
          'tag',
          '-a',
          'v$v',
          '-m',
          'TaskFlow $v',
        ], workingDirectory: root.path);
        if (r.exitCode != 0)
          throw ReleaseException('git tag failed: ${r.stderr}');
        stdout.writeln(
          'created local tag v$v. Not pushed: `git push origin v$v` is yours.',
        );
      default:
        throw ReleaseException('unknown command ${args.first}');
    }
    return 0;
  } on ReleaseException catch (e) {
    stderr.writeln('release: $e');
    return 1;
  }
}
