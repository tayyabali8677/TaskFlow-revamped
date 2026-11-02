/// P3-T14: the Android manifest declares what the focus foreground service
/// needs. Android cannot run here, so this reads the file: a missing
/// permission or a service type that differs from the one the Dart call passes
/// crashes the app on a device (`MissingForegroundServiceTypeException`,
/// `SecurityException`) and nothing else in the suite would notice.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final dart = File('lib/src/notifications/android_focus_presence.dart')
      .readAsStringSync();

  test('declares the permissions a foreground service and its alert need', () {
    for (final p in [
      'android.permission.FOREGROUND_SERVICE',
      'android.permission.FOREGROUND_SERVICE_SPECIAL_USE',
      'android.permission.POST_NOTIFICATIONS',
    ]) {
      expect(manifest, contains('<uses-permission android:name="$p"/>'),
          reason: p);
    }
  });

  test('declares the plugin service with the type the Dart call uses', () {
    final service = RegExp(
      r'<service\b[^>]*ForegroundService[\s\S]*?</service>',
    ).firstMatch(manifest);
    expect(service, isNotNull, reason: 'no <service> for ForegroundService');
    final text = service![0]!;
    expect(
      text,
      contains(
        'android:name="com.dexterous.flutterlocalnotifications'
        '.ForegroundService"',
      ),
    );
    expect(text, contains('android:exported="false"'));
    expect(text, contains('android:foregroundServiceType="specialUse"'));
    expect(text, contains('android:stopWithTask="false"'));
    expect(text, contains('PROPERTY_SPECIAL_USE_FGS_SUBTYPE'));
    // The same type, by name, in the Dart call.
    expect(dart, contains('foregroundServiceTypeSpecialUse'));
  });

  test('is not restarted with a null intent', () {
    // The plugin service dereferences its start intent; a sticky restart
    // would crash it.
    expect(dart, contains('startNotSticky'));
    expect(dart, isNot(contains('startSticky')));
  });
}
