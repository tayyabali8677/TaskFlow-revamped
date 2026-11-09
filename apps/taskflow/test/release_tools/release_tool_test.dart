import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../../../tool/release.dart' as release;

const _pubspec = '''
name: taskflow
version: 0.1.0+100
msix_config:
  display_name: TaskFlow
  msix_version: 0.1.0.0
  capabilities: privateNetworkClientServer
''';

const _changelog = '''
# Changelog

Format: Keep a Changelog.

## [Unreleased]

### Added
- Pre-update backup.

## [0.1.0] - 2026-11-01

- First build.
''';

void main() {
  late Directory root;
  setUp(() {
    root = Directory.systemTemp.createTempSync('tf_release_');
    Directory(p.join(root.path, 'apps', 'taskflow'))
        .createSync(recursive: true);
    File(p.join(root.path, 'apps', 'taskflow', 'pubspec.yaml'))
        .writeAsStringSync(_pubspec);
    File(p.join(root.path, 'CHANGELOG.md')).writeAsStringSync(_changelog);
  });
  tearDown(() => root.deleteSync(recursive: true));

  String pubspec() =>
      File(p.join(root.path, 'apps', 'taskflow', 'pubspec.yaml'))
          .readAsStringSync();
  String log() => File(p.join(root.path, 'CHANGELOG.md')).readAsStringSync();

  group('version-from-tag', () {
    test('code is major*10000 + minor*100 + patch', () {
      final v = release.Version.tryParseTag('v1.2.3')!;
      expect(v.versionCode(), 10203);
      expect(v.versionCode(7), 10210);
      expect(v.msix, '1.2.3.0');
      expect('$v', '1.2.3');
    });

    test('rejects anything but vX.Y.Z', () {
      for (final bad in [
        '1.2.3',
        'v1.2',
        'v1.2.3-rc.1',
        'v1.100.0',
        'v1.0.100',
        ''
      ]) {
        expect(release.Version.tryParseTag(bad), isNull, reason: bad);
      }
    });

    test('codes grow with versions', () {
      final a = release.Version.tryParse('0.9.99')!;
      final b = release.Version.tryParse('1.0.0')!;
      expect(b.versionCode(), greaterThan(a.versionCode()));
    });
  });

  group('bump', () {
    test('patch/minor/major compute the next version', () {
      final v = release.Version.tryParse('1.2.3')!;
      expect('${release.nextVersion(v, 'patch')}', '1.2.4');
      expect('${release.nextVersion(v, 'minor')}', '1.3.0');
      expect('${release.nextVersion(v, 'major')}', '2.0.0');
      expect('${release.nextVersion(v, '1.9.0')}', '1.9.0');
      expect(() => release.nextVersion(v, 'huge'),
          throwsA(isA<release.ReleaseException>()));
    });

    test('rewrites pubspec, msix_version and the changelog together', () {
      final v = release.bumpFiles(root, 'minor', date: '2026-12-01');
      expect('$v', '0.2.0');
      expect(pubspec(), contains('version: 0.2.0+200'));
      expect(pubspec(), contains('  msix_version: 0.2.0.0'));
      expect(pubspec(), contains('capabilities: privateNetworkClientServer'));
      final text = log();
      expect(text, contains('## [Unreleased]\n\n## [0.2.0] - 2026-12-01'));
      expect(text.indexOf('Pre-update backup'),
          greaterThan(text.indexOf('## [0.2.0]')));
      expect(text.indexOf('Pre-update backup'),
          lessThan(text.indexOf('## [0.1.0]')));
      // The old release is untouched.
      expect(text, contains('## [0.1.0] - 2026-11-01\n\n- First build.'));
    });

    test('an empty Unreleased section refuses and changes nothing', () {
      File(p.join(root.path, 'CHANGELOG.md')).writeAsStringSync(
          '# Changelog\n\n## [Unreleased]\n\n## [0.1.0] - 2026-11-01\n\n- x\n');
      expect(() => release.bumpFiles(root, 'patch', date: '2026-12-01'),
          throwsA(isA<release.ReleaseException>()));
      expect(pubspec(), _pubspec);
    });

    test('refuses a version that is not newer', () {
      expect(() => release.bumpFiles(root, '0.1.0', date: '2026-12-01'),
          throwsA(isA<release.ReleaseException>()));
      expect(() => release.bumpFiles(root, '0.0.9', date: '2026-12-01'),
          throwsA(isA<release.ReleaseException>()));
      expect(pubspec(), _pubspec);
    });

    test('refuses a bad date', () {
      expect(() => release.bumpFiles(root, 'patch', date: 'tomorrow'),
          throwsA(isA<release.ReleaseException>()));
    });
  });

  group('check-version and changelog-section', () {
    test('a bumped tree is consistent with its tag', () {
      release.bumpFiles(root, 'patch', date: '2026-12-01');
      release.checkVersion(root, release.Version.tryParse('0.1.1')!);
    });

    test('FAILING FIXTURE: tag on an unbumped tree', () {
      expect(
        () => release.checkVersion(root, release.Version.tryParse('0.2.0')!),
        throwsA(isA<release.ReleaseException>()),
      );
    });

    test('FAILING FIXTURE: msix_version out of step', () {
      release.bumpFiles(root, 'patch', date: '2026-12-01');
      final f = File(p.join(root.path, 'apps', 'taskflow', 'pubspec.yaml'));
      f.writeAsStringSync(
          f.readAsStringSync().replaceFirst('0.1.1.0', '0.1.0.0'));
      expect(
        () => release.checkVersion(root, release.Version.tryParse('0.1.1')!),
        throwsA(isA<release.ReleaseException>()),
      );
    });

    test('extracts one version section as the release notes', () {
      release.bumpFiles(root, 'patch', date: '2026-12-01');
      final notes =
          release.changelogSection(log(), release.Version.tryParse('0.1.1')!);
      expect(notes, contains('Pre-update backup'));
      expect(notes, isNot(contains('First build')));
      expect(
        () =>
            release.changelogSection(log(), release.Version.tryParse('9.9.9')!),
        throwsA(isA<release.ReleaseException>()),
      );
    });
  });

  test('the real repository is consistent with its own version', () {
    final repo = Directory('../..');
    final v = release.readPubspecVersion(
        File('${repo.path}/apps/taskflow/pubspec.yaml').readAsStringSync());
    release.checkVersion(repo, v);
  });
}
