/// P16-L3: predictive back needs the application to opt in
/// (`android:enableOnBackInvokedCallback`); without it Android 13+ ignores the
/// framework's back handling and every `PopScope` (discard confirm, focus
/// lock, select mode, back to Today) would be bypassed on 14+ gesture
/// navigation. Android cannot run here, so this reads the file.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('the application opts in to the on-back-invoked callback', () {
    final application = RegExp(r'<application\b[^>]*>', dotAll: true)
        .firstMatch(manifest)!
        .group(0)!;
    expect(
      application,
      contains('android:enableOnBackInvokedCallback="true"'),
    );
  });

  test('no activity opts out again', () {
    expect(manifest, isNot(contains('enableOnBackInvokedCallback="false"')));
  });
}
