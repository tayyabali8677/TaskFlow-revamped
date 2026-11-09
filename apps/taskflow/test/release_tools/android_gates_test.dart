import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../../../tool/check_android_permissions.dart' as perms;
import '../../../../tool/check_gms_free.dart' as gms;

const _root = '../..';

String _manifest(Iterable<String> permissions, {String extra = ''}) => '''
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <!-- <uses-permission android:name="android.permission.COMMENTED_OUT"/> -->
${permissions.map((n) => '  <uses-permission android:name="$n"/>').join('\n')}
  <application android:label="TaskFlow">
$extra
  </application>
</manifest>
''';

/// A real merged manifest declares more than our source file does.
const _good = [
  'android.permission.POST_NOTIFICATIONS',
  'android.permission.INTERNET',
  'com.tayyabali.taskflow.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION',
];

ProcessResult _dart(List<String> args) =>
    Process.runSync('dart', args, workingDirectory: _root);

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('tf_gates_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  group('permission audit', () {
    final allowed = perms.parseAllowed(
      File('$_root/tool/android_permissions_allowed.txt').readAsStringSync(),
    );

    test('the checked-in manifest passes the checked-in allow list', () {
      final xml = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(perms.unapprovedPermissions(xml, allowed), isEmpty);
      expect(perms.declaredPermissions(xml), isNotEmpty);
    });

    test('comments are ignored, duplicates collapse', () {
      final xml = _manifest([..._good, ..._good]);
      expect(perms.declaredPermissions(xml), hasLength(_good.length));
      expect(perms.unapprovedPermissions(xml, allowed), isEmpty);
    });

    test('FAILING FIXTURE: a new permission is reported', () {
      final xml = _manifest([..._good, 'android.permission.RECORD_AUDIO']);
      expect(perms.unapprovedPermissions(xml, allowed), [
        'android.permission.RECORD_AUDIO',
      ]);
    });

    test('USE_EXACT_ALARM stays rejected (decision recorded in the manifest)',
        () {
      expect(allowed, isNot(contains('android.permission.USE_EXACT_ALARM')));
      expect(allowed, contains('android.permission.SCHEDULE_EXACT_ALARM'));
    });

    test('CLI exits 1 on the failing fixture and 0 on the good one', () {
      final bad = File(p.join(tmp.path, 'bad.xml'))
        ..writeAsStringSync(
          _manifest([..._good, 'android.permission.SYSTEM_ALERT_WINDOW']),
        );
      final good = File(p.join(tmp.path, 'good.xml'))
        ..writeAsStringSync(_manifest(_good));
      const list =
          'tool/android_permissions_allowed.txt'; // cwd is the repo root
      final failed = _dart([
        'tool/check_android_permissions.dart',
        bad.path,
        list,
      ]);
      expect(failed.exitCode, 1);
      expect(failed.stderr, contains('SYSTEM_ALERT_WINDOW'));
      expect(
        _dart(['tool/check_android_permissions.dart', good.path, list])
            .exitCode,
        0,
      );
    });
  });

  group('GMS-free gate', () {
    test('clean manifest and dependency text pass', () {
      expect(gms.findGmsHits('m', _manifest(_good)), isEmpty);
      expect(
        gms.findGmsHits(
            'd', '+--- androidx.core:core:1.13.1\n+--- io.flutter:x'),
        isEmpty,
      );
    });

    test('FAILING FIXTURE: gms meta-data in the merged manifest', () {
      final xml = _manifest(
        _good,
        extra: '<meta-data android:name="com.google.android.gms.version" '
            'android:value="1"/>',
      );
      expect(gms.findGmsHits('m', xml), hasLength(1));
    });

    test('FAILING FIXTURE: play-services and firebase in the dependency graph',
        () {
      const deps = '''
+--- androidx.core:core:1.13.1
+--- com.google.android.gms:play-services-basement:18.3.0
\\--- com.google.firebase:firebase-common:21.0.0
''';
      expect(gms.findGmsHits('d', deps), hasLength(2));
    });

    test('FAILING FIXTURE: a Firebase Dart package in pubspec.lock', () {
      const lock = '''
packages:
  firebase_core:
    dependency: "direct main"
  intl:
    dependency: "direct main"
''';
      expect(gms.findForbiddenPackages('lock', lock), hasLength(1));
      expect(
          gms.findForbiddenPackages('lock', 'packages:\n  intl:\n'), isEmpty);
    });

    test('CLI exits 1 on a failing fixture, 0 on clean, 2 on an empty input',
        () {
      final bad = File(p.join(tmp.path, 'bad.xml'))
        ..writeAsStringSync(_manifest(
          _good,
          extra: '<service android:name="com.google.firebase.messaging.X"/>',
        ));
      final good = File(p.join(tmp.path, 'good.xml'))
        ..writeAsStringSync(_manifest(_good));
      final empty = File(p.join(tmp.path, 'empty.txt'))..writeAsStringSync('');
      expect(
        _dart(['tool/check_gms_free.dart', '--manifest', bad.path]).exitCode,
        1,
      );
      expect(
        _dart(['tool/check_gms_free.dart', '--manifest', good.path]).exitCode,
        0,
      );
      expect(
        _dart(['tool/check_gms_free.dart', '--deps', empty.path]).exitCode,
        2,
      );
    });
  });
}
